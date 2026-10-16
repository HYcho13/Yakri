import unittest
from ocr_quality import distance, evaluate, train, wilson


def sample(i, good=True):
    return dict(sample_id=str(i), group_id=str(i), platform='ios', status='ok', truth_names=['가상약정 10mg'],
                predicted_names=['가상약정 10mg' if good else '가상약정 100mg'],
                features=dict(blur_score=100 if good else 1, contrast=30, skew_degrees=0, text_height_px=15, candidate_count=1))


class QualityTest(unittest.TestCase):
    def test_empty_is_not_accuracy(self):
        self.assertIsNone(evaluate([])['accuracy'])
    def test_dose_errors_and_exceptions_count(self):
        a,b,c=sample(1),sample(2,False),sample(3)
        c.update(status='timeout', predicted_names=[])
        r=evaluate([a,b,c])
        self.assertAlmostEqual(r['prescription_exact_accuracy'],1/3)
        self.assertEqual(r['exception_counts'], {'timeout':1})
        self.assertAlmostEqual(r['name_recall'],1/3)
    def test_cluster_interval(self):
        a,b=sample(1),sample(2,False); b['group_id']=a['group_id']
        r=evaluate([a,b]); self.assertEqual(r['groups'],1)
        self.assertEqual(r['group_exact_wilson_95'],wilson(0,1))
    def test_cer_insertion_can_exceed_one(self):
        a=sample(1);a.update(truth_text='가',predicted_text='가나다')
        self.assertEqual(evaluate([a])['character_error_rate'],2)
    def test_small_training_refused(self):
        with self.assertRaises(ValueError):train([sample(1)])
    def test_group_split_and_finite_draft(self):
        rows=[sample(i,i%2==0) for i in range(100)]
        m=train(rows)
        self.assertEqual(m['state'],'offline_draft_not_for_app')
        self.assertLess(m['holdout_brier'],m['baseline_brier'])
        self.assertEqual(m['train_groups']+m['test_groups'],100)
    def test_duplicate_and_nonfinite_rejected(self):
        with self.assertRaises(ValueError):evaluate([sample(1),sample(1)])
        rows=[sample(i,i%2==0) for i in range(100)]; rows[0]['features']['contrast']=float('nan')
        with self.assertRaises(ValueError):train(rows)


if __name__ == '__main__':unittest.main()
