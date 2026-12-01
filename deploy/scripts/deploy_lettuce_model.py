from ultralytics import YOLO

model = YOLO('../runs/cls/lettuce_distill/weights/best.pt')

#export onnx
model.export(format='onnx', imgsz=224, simplify=True)
#export tflite(faster but could be breaking)
model.export(format='tflite', imgsz=224)
