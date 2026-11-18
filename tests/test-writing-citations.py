"""Synthetic DOCX tests: no Zotero library or Word connection is used."""

import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from xml.sax.saxutils import escape, quoteattr
import zipfile


SCRIPT = Path(__file__).resolve().parents[1] / "skills/wd-writing/scripts/audit_docx_citations.py"
SPEC = importlib.util.spec_from_file_location("audit_docx_citations", SCRIPT)
AUDIT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(AUDIT)
PAYLOAD = json.dumps({"citationItems": [{"id": 42, "uris": ["https://zotero.org/users/1/items/ABCD1234"],
                                          "itemData": {"title": "PRIVATE_REFERENCE_TITLE"}}]})
INSTRUCTION = " ADDIN ZOTERO_ITEM CSL_CITATION " + PAYLOAD


def complex_field(chunks, close=True):
    result = '<w:r><w:fldChar w:fldCharType="begin"/></w:r>'
    result += "".join('<w:r><w:instrText xml:space="preserve">' + escape(chunk) + '</w:instrText></w:r>' for chunk in chunks)
    result += '<w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>PRIVATE_DISPLAY_TEXT</w:t></w:r>'
    return result + ('<w:r><w:fldChar w:fldCharType="end"/></w:r>' if close else '')


def document(body, namespace="http://schemas.openxmlformats.org/wordprocessingml/2006/main"):
    return '<w:document xmlns:w=' + quoteattr(namespace) + '><w:body><w:p>' + body + '</w:p></w:body></w:document>'


class CitationAuditTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def docx(self, body, namespace="http://schemas.openxmlformats.org/wordprocessingml/2006/main"):
        path = self.root / "test.docx"
        with zipfile.ZipFile(path, "w") as package:
            package.writestr("word/document.xml", document(body, namespace))
        return path

    def test_split_complex_simple_and_bibliography_fields(self):
        body = complex_field([INSTRUCTION[:12], INSTRUCTION[12:59], INSTRUCTION[59:]])
        body += '<w:fldSimple w:instr=' + quoteattr(INSTRUCTION) + '><w:r><w:t>2</w:t></w:r></w:fldSimple>'
        body += complex_field([' ADDIN ZOTERO_BIBL {"uncited":[],"omitted":[],"custom":[]} '])
        report = AUDIT.audit_docx(self.docx(body))
        self.assertEqual(report["status"], "ok")
        self.assertEqual(report["counts"]["complex_fields"], 2)
        self.assertEqual(report["counts"]["simple_fields"], 1)
        self.assertEqual(report["counts"]["zotero_citation_fields"], 2)
        self.assertEqual(report["counts"]["zotero_bibliography_fields"], 1)
        self.assertEqual(report["counts"]["citation_json_valid"], 2)
        self.assertFalse(report["native_refresh_verified"])
        output = json.dumps(report)
        for secret in ("PRIVATE_REFERENCE_TITLE", "PRIVATE_DISPLAY_TEXT", "ABCD1234", "citationItems"):
            self.assertNotIn(secret, output)

    def test_static_citations_are_normal_not_native(self):
        report = AUDIT.audit_docx(self.docx('<w:r><w:t>Statement [1]. References: author (2020).</w:t></w:r>'))
        self.assertEqual(report["status"], "ok")
        self.assertEqual(report["counts"]["zotero_citation_fields"], 0)
        self.assertEqual(report["document_status"], "structural_audit_only")

    def test_strict_ooxml_fields_are_detected_without_rewriting(self):
        body = complex_field([INSTRUCTION[:23], INSTRUCTION[23:]])
        body += '<w:fldSimple w:instr=' + quoteattr(INSTRUCTION) + '/>'
        body += '<w:fldSimple w:instr=' + quoteattr(' ADDIN ZOTERO_BIBL {} ') + '/>'
        source = self.docx(body, namespace="http://purl.oclc.org/ooxml/wordprocessingml/main")
        before = hashlib.sha256(source.read_bytes()).hexdigest()
        report = AUDIT.audit_docx(source)
        self.assertEqual(report["status"], "ok")
        self.assertEqual(report["counts"]["strict_xml_parts"], 1)
        self.assertEqual(report["counts"]["zotero_citation_fields"], 2)
        self.assertEqual(report["counts"]["zotero_bibliography_fields"], 1)
        self.assertEqual(report["counts"]["citation_json_valid"], 2)
        self.assertFalse(report["native_refresh_verified"])
        self.assertEqual(before, hashlib.sha256(source.read_bytes()).hexdigest())

    def test_replaced_field_instruction_is_revision_dependent_not_bad_json(self):
        new = '<w:r><w:instrText>' + escape(INSTRUCTION.replace('"id": 42', '"id": 43')) + '</w:instrText></w:r>'
        for tracked, old_tag in ((True, "delInstrText"), (False, "delInstrText"), (True, "instrText")):
            with self.subTest(revision_wrappers=tracked, old_instruction_tag=old_tag):
                old = '<w:r><w:' + old_tag + '>' + escape(INSTRUCTION) + '</w:' + old_tag + '></w:r>'
                instructions = '<w:del>' + old + '</w:del><w:ins>' + new + '</w:ins>' if tracked else old + new
                body = '<w:r><w:fldChar w:fldCharType="begin"/></w:r>' + instructions
                body += '<w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>1</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r>'
                source = self.docx(body)
                before = hashlib.sha256(source.read_bytes()).hexdigest()
                result = subprocess.run([sys.executable, str(SCRIPT), str(source)], capture_output=True, text=True)
                self.assertEqual(result.returncode, 0, result.stderr)
                report = json.loads(result.stdout)
                self.assertEqual(report["status"], "warnings")
                self.assertEqual(report["counts"]["zotero_citation_fields"], 1)
                self.assertEqual(report["counts"]["revision_dependent_fields"], 1)
                self.assertEqual(report["counts"]["citation_json_skipped_revision"], 1)
                self.assertEqual(report["counts"]["citation_json_invalid"], 0)
                self.assertEqual(report["counts"]["citation_json_valid"], 0)
                self.assertFalse(report["native_refresh_verified"])
                self.assertNotIn("PRIVATE_REFERENCE_TITLE", result.stdout)
                self.assertEqual(before, hashlib.sha256(source.read_bytes()).hexdigest())

    def test_bad_json_and_unbalanced_fields_are_errors(self):
        body = complex_field([' ADDIN ZOTERO_ITEM CSL_CITATION {"citationItems":'])
        body += complex_field([INSTRUCTION], close=False)
        report = AUDIT.audit_docx(self.docx(body))
        self.assertEqual(report["status"], "error")
        self.assertEqual(report["counts"]["citation_json_invalid"], 1)
        self.assertEqual(report["counts"]["field_structure_errors"], 1)
        self.assertEqual(report["counts"]["zotero_citation_fields"], 2)

    def test_missing_identity_and_tracked_content_are_reported(self):
        body = '<w:ins>' + complex_field([' ADDIN ZOTERO_ITEM CSL_CITATION {"citationItems":[{}]}']) + '</w:ins>'
        body += '<w:del><w:r><w:delText>PRIVATE_DELETED_TEXT</w:delText></w:r></w:del><w:r><w:rPr><w:rPrChange/></w:rPr></w:r>'
        report = AUDIT.audit_docx(self.docx(body))
        self.assertEqual(report["counts"]["items_missing_id"], 1)
        self.assertEqual(report["counts"]["items_missing_uri"], 1)
        self.assertEqual(report["counts"]["tracked_insertions"], 1)
        self.assertEqual(report["counts"]["tracked_deletions"], 1)
        self.assertEqual(report["counts"]["tracked_format_changes"], 1)
        self.assertEqual(report["counts"]["citation_json_valid"], 1)
        self.assertEqual(report["counts"]["revision_dependent_fields"], 0)
        self.assertEqual(report["status"], "warnings")
        self.assertNotIn("PRIVATE_DELETED_TEXT", json.dumps(report))

    def test_bad_zip_and_invalid_xml_fail_without_source_details(self):
        source = self.root / "invalid.docx"
        source.write_bytes(b"PRIVATE_NOT_A_ZIP")
        result = subprocess.run([sys.executable, str(SCRIPT), str(source)], capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        report = json.loads(result.stdout)
        self.assertEqual(report["status"], "error")
        self.assertNotIn("PRIVATE_NOT_A_ZIP", result.stdout + result.stderr)
        with zipfile.ZipFile(source, "w") as package:
            package.writestr("word/document.xml", "<broken>")
        self.assertEqual(AUDIT.audit_docx(source)["status"], "error")

    def test_cli_report_and_source_hash_unchanged_and_overwrite_refused(self):
        source = self.docx(complex_field([INSTRUCTION]))
        before = hashlib.sha256(source.read_bytes()).hexdigest()
        target = self.root / "audit.json"
        result = subprocess.run([sys.executable, str(SCRIPT), str(source), "--output", str(target)], capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), json.loads(target.read_text(encoding="utf-8")))
        self.assertEqual(before, hashlib.sha256(source.read_bytes()).hexdigest())
        refused = subprocess.run([sys.executable, str(SCRIPT), str(source), "--output", str(source)], capture_output=True, text=True)
        self.assertNotEqual(refused.returncode, 0)
        self.assertEqual(before, hashlib.sha256(source.read_bytes()).hexdigest())
        error_source = self.docx(complex_field([INSTRUCTION], close=False))
        failed = subprocess.run([sys.executable, str(SCRIPT), str(error_source)], capture_output=True, text=True)
        self.assertNotEqual(failed.returncode, 0)


if __name__ == "__main__":
    unittest.main()
