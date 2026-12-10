# TrashNet Waste Classifier

**Live demo: [trashnet-web.vercel.app](https://trashnet-web.vercel.app/)**

Six-class waste classification from a single photo: cardboard, glass, metal, paper, plastic and general trash. The project trains a small CNN from scratch and a MobileNetV2 transfer-learning model on the same split, then compares them on a held-out test set. MobileNetV2 reaches **87.0% test accuracy** and **0.851 macro-F1**, about 10 points above the from-scratch baseline.

Graduation project for the *Machine Learning for Business* track at the National Telecommunication Institute (NTI), Cairo.

![Confusion matrices](artifacts/evaluation/confusion-matrices.png)

## Results

Both models are trained on the same 1,764 images, model selection uses validation macro-F1 only, and every number below is measured on the same 377 test images.

| Model | Test accuracy | Macro-F1 | Validation macro-F1 | Selected epoch |
| --- | --- | --- | --- | --- |
| CNN trained from scratch | 76.9% | 0.750 | 0.734 | 22 |
| MobileNetV2 (ImageNet transfer) | **87.0%** | **0.851** | 0.856 | 13 |

MobileNetV2 per class on the test set:

| Class | Precision | Recall | F1 | Test images |
| --- | --- | --- | --- | --- |
| Cardboard | 0.964 | 0.883 | 0.922 | 60 |
| Glass | 0.889 | 0.853 | 0.871 | 75 |
| Metal | 0.820 | 0.820 | 0.820 | 61 |
| Paper | 0.920 | 0.910 | 0.915 | 89 |
| Plastic | 0.842 | 0.889 | 0.865 | 72 |
| Trash | 0.640 | 0.800 | 0.711 | 20 |

`trash` is the weakest class: it holds 137 images in the whole dataset and mixes several materials, so it collects most of the residual errors. Glass and metal are confused with each other in the same way, which is the confusion the confusion matrix shows most clearly.

![Learning curves](artifacts/evaluation/learning-curves.png)

The full report, including the confusion matrix per model and the training curves, is in [`artifacts/evaluation/report.html`](artifacts/evaluation/report.html). Per-image predictions for both models are in [`artifacts/evaluation/predictions.csv`](artifacts/evaluation/predictions.csv).

## Dataset

The dataset is [TrashNet](https://github.com/garythung/trashnet#dataset) by Gary Thung and Mindy Yang: 2,527 images of single waste objects on a white background, six classes.

- The images are committed under `data/dataset-resized/` so the repository reproduces end to end without a download step.
- Source archive: `https://raw.githubusercontent.com/garythung/trashnet/master/data/dataset-resized.zip`, sha256 `0bf472790f8b20e5c950d5b5012a9d38af0d3392efd65f8ce171334fc16b07c2`. `trashnet/prepare.py` re-downloads and verifies it if `data/dataset-resized/` is missing.
- Six images form three byte-identical pairs carrying conflicting labels. They are recorded in [`data/excluded_images.csv`](data/excluded_images.csv) and excluded, leaving **2,521 images**.
- The split (seed 42, 70/15/15, stratified per class) is frozen in [`data/splits.csv`](data/splits.csv): 1,764 train, 380 validation, 377 test. [`data/summary.json`](data/summary.json) records the class counts.
- Dataset license: MIT, Copyright (c) 2017 Gary Thung, kept in [`data/TRASHNET-LICENSE.txt`](data/TRASHNET-LICENSE.txt).

## Repository layout

```
trashnet/            Python package
  prepare.py         download, verify, deduplicate and split the images
  images.py          dataset, preprocessing and augmentation
  cnn.py             CNN built from scratch
  mobilenet.py       MobileNetV2 with ImageNet weights
  models.py          model factory and checkpoint loading
  train.py           training loop, class weights, early stopping
  metrics.py         confusion matrix and classification scores
  evaluate.py        test-set evaluation and report generation
  demo.py            Gradio demo
artifacts/
  models/            cnn.pt, mobilenetv2.pt
  evaluation/        report.html, metrics.json, predictions.csv, plots
  history/           per-epoch training logs
  examples/          one sample image per class, used by the demo
data/                splits, exclusions, summary, license, images
TEAM.md              five-member work breakdown (Arabic)
```

## Run it locally

Python 3.12 is recommended. The checkpoints in `artifacts/models/` are committed, so the demo runs without training anything.

```bash
git clone https://github.com/goo-ggg/trashnet-waste-classifier.git
cd trashnet-waste-classifier
python -m venv .venv

# Windows
.venv\Scripts\activate
# macOS / Linux
source .venv/bin/activate

pip install torch==2.9.1 torchvision==0.24.1
pip install -r requirements.txt
python -m trashnet.demo
```

The demo opens on `http://127.0.0.1:7860`. Upload a photo or pick one of the bundled examples, then switch between the two models to compare their predictions. Pass `--no-browser` to skip opening the browser tab and `--port` to change the port.

On Windows the three `.cmd` launchers do the same thing: `Set Up Project.cmd` builds `.venv` and installs the dependencies, `Open Demo.cmd` starts the demo, and `Run Training.cmd` reruns the whole pipeline.

## Reproduce the results

```bash
python -m trashnet.prepare                 # verify the archive, rebuild splits.csv
python -m trashnet.train cnn               # 22 epochs by default
python -m trashnet.train mobilenetv2       # 35 epochs by default
python -m trashnet.evaluate                # test-set metrics and report.html
```

Everything is seeded, and `prepare` is idempotent: it reuses `data/dataset-resized/` when it is already there. Training writes `artifacts/models/<model>.pt`, `artifacts/history/<model>.csv` and, after `evaluate`, the files in `artifacts/evaluation/`.

## How it works

- **Preprocessing.** Every image is EXIF-rotated, converted to RGB and padded to 160x160 with the dataset's background colour, so nothing is cropped away.
- **Augmentation.** Random horizontal flip, small affine jitter (16 degrees, 7% translation, 0.9-1.07 scale) and mild colour jitter, applied to training images only.
- **Class imbalance.** The loss is weighted by the inverse square root of class frequency, so `trash` (96 training images) is not drowned out by `paper` (416).
- **CNN baseline.** Four convolutional blocks (24, 48, 72, 96 filters), batch norm, max pooling, dropout, and a linear head over six classes, trained from random initialisation.
- **Transfer learning.** MobileNetV2 features are frozen and pre-computed once (original image plus two augmented passes), then only the six-way classifier head is trained on the cached features.
- **Selection and stopping.** The checkpoint with the best validation macro-F1 is kept, the learning rate halves after three flat epochs, and training stops after seven epochs without improvement.

## Team

Five members, one work package each: data preparation, the CNN baseline, MobileNetV2 transfer learning, evaluation and error analysis, and the demo. Responsibilities, deliverables and the verification each member runs are in [`TEAM.md`](TEAM.md) (Arabic).

## License

The code in this repository is released under the MIT License, Copyright (c) 2026 Ibrahim Elbyaly; see [`LICENSE`](LICENSE). The TrashNet dataset keeps its own MIT license from Gary Thung, reproduced in [`data/TRASHNET-LICENSE.txt`](data/TRASHNET-LICENSE.txt). MobileNetV2 weights come from torchvision under the BSD-3-Clause license.

---

## بالعربي

مشروع تخرج في تراك *Machine Learning for Business* بالمعهد القومي للاتصالات: موديل بيصنّف صورة قطعة مخلفات واحدة إلى ست فئات — كرتون، زجاج، معدن، ورق، بلاستيك، ومخلفات أخرى.

- **النتيجة:** MobileNetV2 وصل ٨٧٪ دقة و0.851 ماكرو-F1 على مجموعة الاختبار، أعلى بحوالي ١٠ نقاط من CNN اتدربت من الصفر (76.9٪).
- **الداتا:** TrashNet الأصلية ٢٥٢٧ صورة. استبعدنا ٦ صور لأنها مكررة بايت-ببايت بتصنيفات متعارضة، فبقي ٢٥٢١ صورة مقسومة ١٧٦٤ تدريب و٣٨٠ تحقق و٣٧٧ اختبار.
- **التشغيل:** `pip install -r requirements.txt` وبعدها `python -m trashnet.demo` لفتح الديمو محليًا، أو `python -m trashnet.train mobilenetv2` لإعادة التدريب.
- **التقرير الكامل:** [`artifacts/evaluation/report.html`](artifacts/evaluation/report.html)، وتقسيمة الشغل بين الخمسة في [`TEAM.md`](TEAM.md).
- **الديمو أونلاين:** [trashnet-web.vercel.app](https://trashnet-web.vercel.app/)
