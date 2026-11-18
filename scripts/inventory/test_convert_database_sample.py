import copy
import csv
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import subprocess
import sys

from convert_database_sample import (
    ConversionError, MEDICINE_FIELDS, STOCK_FIELDS, convert, read_csv, write_result,
)

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'data/samples/external/database_sample_pharmacy_v2'


class SampleConversionTests(unittest.TestCase):
    def setUp(self):
        self.stocks = read_csv(SOURCE/'inventory_stocks.csv', STOCK_FIELDS)
        self.medicines = read_csv(SOURCE/'medicines.csv', MEDICINE_FIELDS)
        self.mapping = json.loads((ROOT/'data/samples/mappings/database_sample_v2.demo.json').read_text())

    def run_conversion(self, **kwargs):
        return convert(self.stocks, self.medicines, self.mapping, '2026-11-17T00:00:00Z',
                       acknowledge_synthetic=True, exclude_expired=True, **kwargs)

    def test_public_sample_totals_and_branch_isolation(self):
        result = self.run_conversion()
        self.assertEqual((result['source_rows'], result['output_rows']), (10, 9))
        self.assertEqual(len(result['branches']), 7)
        self.assertEqual(result['source_quantity'], 1566)
        self.assertEqual(result['output_quantity'], 1516)
        self.assertEqual(result['excluded'][0]['stock_id'], '4')
        self.assertEqual(result['excluded'][0]['quantity'], 50)
        self.assertNotIn('12', result['branches'])
        for rows in result['branches'].values():
            self.assertEqual(len({r['branch_id'] for r in rows}), 1)

    def test_expired_rows_block_without_explicit_exclusion(self):
        with self.assertRaisesRegex(ConversionError, 'exclude-expired'):
            convert(self.stocks, self.medicines, self.mapping, '2026-11-17T00:00:00Z',
                    acknowledge_synthetic=True)

    def test_cli_blocks_expired_before_creating_output(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)/'must-not-exist'
            result = subprocess.run([sys.executable, str(Path(__file__).with_name('convert_database_sample.py')),
                '--stocks', str(SOURCE/'inventory_stocks.csv'), '--medicines', str(SOURCE/'medicines.csv'),
                '--mapping', str(ROOT/'data/samples/mappings/database_sample_v2.demo.json'),
                '--as-of', '2026-11-17T00:00:00Z', '--acknowledge-synthetic', '--output', str(out)],
                text=True, capture_output=True)
            self.assertEqual(result.returncode, 2)
            self.assertIn('exclude-expired', result.stderr)
            self.assertFalse(out.exists())

    def test_requires_synthetic_ack_and_timezone(self):
        for ack, stamp in [(False, '2026-11-17T00:00:00Z'), (True, '2026-11-17')]:
            with self.assertRaises(ConversionError):
                convert(self.stocks, self.medicines, self.mapping, stamp, acknowledge_synthetic=ack)

    def test_zero_is_preserved_and_negative_or_fractional_quantity_rejected(self):
        self.stocks[0]['quantity'] = '0'
        self.assertEqual(next(r for r in self.run_conversion()['branches']['1'] if r['product_code']=='qa-sample-v2-114')['quantity'], 0)
        for quantity in ['-1', '1.2', '1,000', '1000000001']:
            self.stocks[0]['quantity'] = quantity
            with self.assertRaises(ConversionError):
                self.run_conversion()

    def test_explicit_unit_note_and_mock_names_required(self):
        target = self.mapping['medicines']['114']
        for field, value in [('unit_note', ''), ('unit', '정'), ('product_code', '641602130'), ('display_name', '실제 제품')]:
            old = target[field]
            target[field] = value
            with self.assertRaises(ConversionError):
                self.run_conversion()
            target[field] = old

    def test_ambiguous_reference_or_duplicate_id_rejected(self):
        self.stocks[0]['medicine_id'] = '99999'
        with self.assertRaises(ConversionError):
            self.run_conversion()
        self.stocks[0]['medicine_id'] = '114'
        self.stocks.append(copy.deepcopy(self.stocks[0]))
        with self.assertRaisesRegex(ConversionError, '행 ID'):
            self.run_conversion()

    def test_only_same_branch_product_batches_aggregate(self):
        row = copy.deepcopy(self.stocks[0])
        row.update(id='100', batch_number='LOT-SECOND', quantity='3')
        self.stocks.append(row)
        result = self.run_conversion()
        target = next(r for r in result['branches']['1'] if r['product_code']=='qa-sample-v2-114')
        self.assertEqual(target['quantity'], 5)
        self.assertEqual(target['source_stock_ids'], ['1', '100'])
        self.assertEqual(len(result['branches']), 7)

    def test_same_batch_and_mapping_collisions_rejected(self):
        row = copy.deepcopy(self.stocks[0]); row['id'] = '100'
        self.stocks.append(row)
        with self.assertRaisesRegex(ConversionError, '배치'):
            self.run_conversion()
        self.stocks.pop()
        self.mapping['medicines']['1']['product_code'] = 'qa-sample-v2-114'
        with self.assertRaisesRegex(ConversionError, '같은 코드'):
            self.run_conversion()

    def test_exact_headers_and_widths_required(self):
        with tempfile.TemporaryDirectory() as temp:
            file = Path(temp)/'bad.csv'
            file.write_text(','.join(STOCK_FIELDS)+',patient_name\n1,x,1,2029-01-01,1,1,1,private\n')
            with self.assertRaises(ConversionError):
                read_csv(file, STOCK_FIELDS)

    def test_outputs_parse_and_never_overwrite_or_modify_originals(self):
        before = hashlib.sha256((SOURCE/'inventory_stocks.csv').read_bytes()).hexdigest()
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)/'converted'
            result = self.run_conversion()
            write_result(result, out, {}, self.mapping)
            files = list(out.glob('*.csv'))
            self.assertEqual(len(files), 7)
            for file in files:
                with file.open(encoding='utf-8-sig', newline='') as stream:
                    rows = list(csv.DictReader(stream))
                self.assertTrue(all(r['재고수량'].isdigit() for r in rows))
                self.assertTrue(all(r['재고기준시각']=='2026-11-17T00:00:00Z' for r in rows))
            with self.assertRaises(FileExistsError):
                write_result(result, out, {}, self.mapping)
        self.assertEqual(before, hashlib.sha256((SOURCE/'inventory_stocks.csv').read_bytes()).hexdigest())


if __name__ == '__main__':
    unittest.main()
