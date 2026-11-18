#!/usr/bin/env python3
"""Read-only DOCX citation structure audit; never verifies native Zotero Refresh."""

import argparse
from collections import Counter
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
import zlib


W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
STRICT_W = "{http://purl.oclc.org/ooxml/wordprocessingml/main}"
REVISION_TAGS = {W + name for name in ("ins", "del", "moveFrom", "moveTo")}
STORY_PART = re.compile(
    r"word/(?:document|footnotes|endnotes|comments|header\d+|footer\d+)\.xml\Z"
)
ZOTERO_ITEM = re.compile(r"\bADDIN\s+ZOTERO_ITEM\b", re.IGNORECASE)
ZOTERO_BIBL = re.compile(r"\bADDIN\s+ZOTERO_BIBL\b", re.IGNORECASE)
COUNT_NAMES = (
    "xml_parts", "strict_xml_parts", "complex_fields", "simple_fields", "zotero_citation_fields",
    "zotero_bibliography_fields", "citation_json_valid", "citation_json_invalid",
    "citation_items", "items_missing_id", "items_missing_uri",
    "field_structure_errors", "tracked_insertions", "tracked_deletions",
    "tracked_moves_from", "tracked_moves_to", "tracked_format_changes",
    "revision_dependent_fields", "citation_json_skipped_revision", "errors",
)
MESSAGES = {
    "input_unreadable": "The source file could not be read.",
    "invalid_docx_zip": "The source is not a readable DOCX ZIP package.",
    "missing_document_part": "The required main document XML part is missing.",
    "duplicate_xml_part": "A document XML part occurs more than once in the package.",
    "invalid_xml": "A document XML part could not be parsed.",
    "xml_size_limit": "Document XML exceeds the audit's 64 MiB safety limit.",
    "field_end_without_begin": "A complex field ends without a matching begin.",
    "field_separator_without_begin": "A field separator has no matching begin.",
    "field_duplicate_separator": "A complex field contains multiple separators.",
    "field_unclosed": "A complex field is not closed within its XML part.",
    "orphan_instruction": "Field instruction text occurs outside a complex field.",
    "citation_json_invalid": "A Zotero citation payload is missing or invalid JSON.",
    "citation_items_invalid": "A citation payload lacks a nonempty citationItems list.",
    "citation_item_invalid": "A citationItems entry is not an object.",
    "item_id_missing": "A stored citation item has no identifier.",
    "item_uri_missing": "A stored citation item has no nonempty URI string.",
    "tracked_changes_present": "Counts include stored tracked content, not an accepted final view.",
    "revision_dependent_field": "Field instructions cross revision boundaries or contain deleted instructions; JSON validation requires resolving the revision view.",
    "output_refused": "The report must be a new .json file distinct from the source.",
    "output_unwritable": "The report could not be created; the source was not changed.",
}


class Audit:
    def __init__(self, source):
        self.source = Path(source)
        self.counts = Counter({name: 0 for name in COUNT_NAMES})
        self.issues = Counter()

    def issue(self, code, *, error=False, structure=False):
        self.issues[code] += 1
        if error:
            self.counts["errors"] += 1
        if structure:
            self.counts["field_structure_errors"] += 1

    def inspect_instruction(self, instruction, *, revision_dependent=False):
        if revision_dependent:
            self.counts["revision_dependent_fields"] += 1
            self.issue("revision_dependent_field")
        if ZOTERO_BIBL.search(instruction):
            self.counts["zotero_bibliography_fields"] += 1
            return
        marker = ZOTERO_ITEM.search(instruction)
        if not marker:
            return
        self.counts["zotero_citation_fields"] += 1
        if revision_dependent:
            self.counts["citation_json_skipped_revision"] += 1
            return
        payload_start = instruction.find("{", marker.end())
        try:
            if payload_start < 0:
                raise ValueError("Missing payload")
            payload, payload_end = json.JSONDecoder().raw_decode(instruction[payload_start:])
            if not isinstance(payload, dict):
                raise ValueError("Expected object")
            trailing = instruction[payload_start + payload_end:].strip()
            if trailing and not re.fullmatch(r"(?:\\\*\s+(?:MERGEFORMAT|CHARFORMAT)\s*)+", trailing, re.IGNORECASE):
                raise ValueError("Unexpected trailing content")
        except (ValueError, RecursionError):
            self.counts["citation_json_invalid"] += 1
            self.issue("citation_json_invalid", error=True)
            return
        self.counts["citation_json_valid"] += 1
        items = payload.get("citationItems")
        if not isinstance(items, list) or not items:
            self.issue("citation_items_invalid", error=True)
            return
        for item in items:
            self.counts["citation_items"] += 1
            if not isinstance(item, dict):
                self.issue("citation_item_invalid", error=True)
                continue
            if item.get("id") is None or item.get("id") == "":
                self.counts["items_missing_id"] += 1
                self.issue("item_id_missing")
            uris = item.get("uris", [])
            if not isinstance(uris, list):
                uris = []
            uri_present = any(isinstance(uri, str) and uri.strip() for uri in uris)
            uri_present |= isinstance(item.get("uri"), str) and bool(item["uri"].strip())
            if not uri_present:
                self.counts["items_missing_uri"] += 1
                self.issue("item_uri_missing")

    def inspect_xml(self, data):
        try:
            root = ET.fromstring(data)
        except (ET.ParseError, ValueError, LookupError):
            self.issue("invalid_xml", error=True)
            return
        self.counts["xml_parts"] += 1
        # Normalize only the in-memory tree; never rewrite the source package.
        if root.tag.startswith(STRICT_W):
            self.counts["strict_xml_parts"] += 1
        for element in root.iter():
            if element.tag.startswith(STRICT_W):
                element.tag = W + element.tag[len(STRICT_W):]
            for name in list(element.attrib):
                if name.startswith(STRICT_W):
                    element.attrib[W + name[len(STRICT_W):]] = element.attrib.pop(name)
        stack = []
        tracked = {
            W + "ins": "tracked_insertions", W + "del": "tracked_deletions",
            W + "moveFrom": "tracked_moves_from", W + "moveTo": "tracked_moves_to",
        }
        for element, revision_context in iter_with_revision_context(root):
            if element.tag in tracked:
                self.counts[tracked[element.tag]] += 1
            elif element.tag.startswith(W) and element.tag.endswith(("PrChange", "PrExChange")):
                self.counts["tracked_format_changes"] += 1
            if element.tag == W + "fldSimple":
                self.counts["simple_fields"] += 1
                self.inspect_instruction(element.get(W + "instr", ""))
            elif element.tag == W + "fldChar":
                field_type = element.get(W + "fldCharType")
                if stack and revision_context != stack[-1]["revision_context"]:
                    stack[-1]["revision_dependent"] = True
                if field_type == "begin":
                    self.counts["complex_fields"] += 1
                    stack.append({"instruction": [], "separated": False,
                                  "revision_context": revision_context, "revision_dependent": False})
                elif field_type == "separate":
                    if not stack:
                        self.issue("field_separator_without_begin", error=True, structure=True)
                    elif stack[-1]["separated"]:
                        self.issue("field_duplicate_separator", error=True, structure=True)
                    else:
                        stack[-1]["separated"] = True
                elif field_type == "end":
                    if not stack:
                        self.issue("field_end_without_begin", error=True, structure=True)
                    else:
                        field = stack.pop()
                        self.inspect_instruction("".join(field["instruction"]),
                                                 revision_dependent=field["revision_dependent"])
            elif element.tag in (W + "instrText", W + "delInstrText"):
                if stack and not stack[-1]["separated"]:
                    stack[-1]["instruction"].append(element.text or "")
                    if element.tag == W + "delInstrText" or revision_context != stack[-1]["revision_context"]:
                        stack[-1]["revision_dependent"] = True
                elif not stack and (element.text or "").strip():
                    self.issue("orphan_instruction", error=True, structure=True)
        for field in stack:
            self.issue("field_unclosed", error=True, structure=True)
            self.inspect_instruction("".join(field["instruction"]),
                                     revision_dependent=field["revision_dependent"])

    def run(self):
        try:
            with zipfile.ZipFile(self.source) as package:
                if "word/document.xml" not in package.namelist():
                    self.issue("missing_document_part", error=True)
                    return self.report()
                parts = [info for info in package.infolist() if STORY_PART.fullmatch(info.filename)]
                if sum(info.file_size for info in parts) > 64 * 1024 * 1024:
                    self.issue("xml_size_limit", error=True)
                    return self.report()
                seen = set()
                for part in parts:
                    if part.filename in seen:
                        self.issue("duplicate_xml_part", error=True)
                        continue
                    seen.add(part.filename)
                    self.inspect_xml(package.read(part))
        except (zipfile.BadZipFile, RuntimeError, NotImplementedError, EOFError, zlib.error):
            self.issue("invalid_docx_zip", error=True)
        except OSError:
            self.issue("input_unreadable", error=True)
        if any(self.counts[name] for name in tracked_count_names()):
            self.issue("tracked_changes_present")
        return self.report()

    def report(self):
        return {
            "source_file": self.source.name,
            "read_only": True,
            "native_refresh_verified": False,
            "document_status": "structural_audit_only",
            "status": "error" if self.counts["errors"] else ("warnings" if self.issues else "ok"),
            "counts": dict(self.counts),
            "warnings": [
                {"code": code, "count": count, "message": MESSAGES[code]}
                for code, count in sorted(self.issues.items())
            ],
        }


def iter_with_revision_context(root):
    """Yield stored XML order and ancestor revision identities, without accepting edits."""
    pending = [(root, ())]
    while pending:
        element, context = pending.pop()
        if element.tag in REVISION_TAGS:
            context += (id(element),)
        yield element, context
        pending.extend((child, context) for child in reversed(element))


def tracked_count_names():
    return ("tracked_insertions", "tracked_deletions", "tracked_moves_from", "tracked_moves_to", "tracked_format_changes")


def audit_docx(source):
    """Return aggregate structure findings without modifying or exposing source text."""
    return Audit(source).run()


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", type=Path, help="DOCX to inspect without modifying it")
    parser.add_argument("--output", type=Path, help="Optional new .json report file")
    args = parser.parse_args(argv)
    audit = Audit(args.path)
    report = audit.run()
    if args.output:
        if args.output.suffix.lower() != ".json" or args.output.exists() or args.output.resolve() == args.path.resolve():
            audit.issue("output_refused", error=True)
            report = audit.report()
        else:
            try:
                with args.output.open("x", encoding="utf-8") as output:
                    json.dump(report, output, ensure_ascii=True, indent=2)
                    output.write("\n")
            except OSError:
                audit.issue("output_unwritable", error=True)
                report = audit.report()
    print(json.dumps(report, ensure_ascii=True, indent=2))
    return 2 if report["counts"]["errors"] else 0


if __name__ == "__main__":
    sys.exit(main())
