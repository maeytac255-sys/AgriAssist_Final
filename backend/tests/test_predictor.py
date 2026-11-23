import unittest
from types import SimpleNamespace
from unittest.mock import patch

from ml import predictor


class _Value:
    def __init__(self, value):
        self._value = value

    def item(self):
        return self._value

    def tolist(self):
        return self._value


class _Box:
    def __init__(self, class_id, confidence=0.9):
        self.cls = [_Value(class_id)]
        self.conf = [_Value(confidence)]
        self.xyxy = [_Value([1, 2, 3, 4])]


class _Model:
    def __init__(self, names, boxes):
        self.names = names
        self.boxes = boxes

    def predict(self, **_kwargs):
        return [SimpleNamespace(names=self.names, boxes=self.boxes)]


class PredictorClassFilterTests(unittest.TestCase):
    def test_only_supported_classes_are_returned(self):
        model = _Model(
            {0: "brown-planthopper", 1: "rice_leaf_caterpillar"},
            [_Box(0), _Box(1)],
        )

        with patch.object(predictor, "_load_model", return_value=model):
            prediction = predictor.predict_image("unused.jpg")

        self.assertEqual([item["slug"] for item in prediction["detections"]], [
            "brown-planthopper",
        ])
        self.assertEqual(prediction["label"], "Brown Planthopper")

    def test_unsupported_only_results_are_reported_as_no_supported_pest(self):
        model = _Model({0: "grain_spreader_thrips"}, [_Box(0)])

        with patch.object(predictor, "_load_model", return_value=model):
            prediction = predictor.predict_image("unused.jpg")

        self.assertFalse(prediction["detected"])
        self.assertEqual(prediction["detections"], [])
        self.assertIsNone(prediction["slug"])


if __name__ == "__main__":
    unittest.main()
