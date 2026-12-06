import importlib.util
import json
import threading
from pathlib import Path

from .config import settings


class DetectionUnavailable(RuntimeError):
    pass


_model = None
_lock = threading.Lock()


def model_available() -> bool:
    return (
        importlib.util.find_spec("ultralytics") is not None
        and importlib.util.find_spec("cv2") is not None
        and importlib.util.find_spec("numpy") is not None
    )


def weights_available() -> bool:
    """True when the configured weights already exist on disk."""
    return Path(settings.yolo_model_path).exists()


def _load_model():
    global _model
    if _model is not None:
        return _model
    with _lock:
        if _model is None:
            try:
                from ultralytics import YOLO

                _model = YOLO(settings.yolo_model_path)
            except Exception as exc:  # model download or CUDA failure
                raise DetectionUnavailable(
                    "YOLO could not be loaded. Check YOLO_MODEL_PATH and that "
                    "the weights are available."
                ) from exc
    return _model


def run_detection(image_bytes: bytes) -> list[dict]:
    if not model_available():
        raise DetectionUnavailable(
            "Install opencv-python-headless, ultralytics and numpy to enable "
            "AI detection."
        )
    try:
        import cv2
        import numpy as np
    except Exception as exc:
        raise DetectionUnavailable("OpenCV is not available.") from exc

    frame = cv2.imdecode(np.frombuffer(image_bytes, dtype=np.uint8), cv2.IMREAD_COLOR)
    if frame is None:
        raise DetectionUnavailable("The uploaded file is not a readable image.")

    model = _load_model()
    results = model.predict(
        frame, conf=settings.yolo_confidence, verbose=False
    )
    detections: list[dict] = []
    for result in results:
        names = result.names
        for box in result.boxes:
            class_id = int(box.cls[0])
            confidence = float(box.conf[0])
            coords = [round(float(value), 1) for value in box.xyxy[0].tolist()]
            detections.append(
                {
                    "label": str(names.get(class_id, class_id)),
                    "confidence": round(confidence, 3),
                    "bbox": json.dumps(coords),
                }
            )
    return detections