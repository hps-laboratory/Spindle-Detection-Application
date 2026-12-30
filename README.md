# Spindle-Detection-Application

A MATLAB app that detects sleep spindles in overnight EEG (EDF files). It implements a detector based on SST-RUS (synchrosqueezed wavelet transform + RUSBoost) [1].

The app analyzes the C3 channel during stage N2 only. It is intended for research use, not for clinical diagnosis.

## Requirements

- MATLAB. The current code was tested on R2026b (macOS, Apple silicon) with synthetic and real EEG.
- Signal Processing Toolbox
- Wavelet Toolbox
- Statistics and Machine Learning Toolbox

MATLAB is not needed for the standalone version, but the free [MATLAB Runtime](https://www.mathworks.com/products/compiler/matlab-runtime.html) is. Its release must match the MATLAB release used to build the app.

## Input files

The EDF file and the CSV file must have the same base name (e.g. `sub01.edf` and `sub01.csv`).

**EDF**

- It must contain a channel labeled exactly `EEG C3-A2`. Other channels are optional.
- The sampling rate of that channel must match "Sampling rate" in the Setting tab (default 200 Hz). Otherwise the app stops with an error.

**Sleep stage CSV**

- It must have a column named `annotation`, in which stage N2 is written as `N2`.
- Each row is one epoch. Row 1 is the epoch that starts at the beginning of the EDF recording. Epochs are located by row number; the `onset` and `duration` columns are not used, so do not skip rows.

```csv
onset,duration,annotation
1,30,W
2,30,N1
3,30,N2
```

## Usage

1. Run `SpindleAPP.mlapp`.
2. **Setting** tab: choose the folder for figures, and check "Time range" (epoch length in seconds) and "Sampling rate". The bundled model is selected by default. `sample_per_30s` is calculated automatically.
3. **Preprocessing** tab: select the EDF file, the sleep stage file and the feature folder, then click **Calculate Feature Matrix**.
4. **Sleep Spindle Detection** tab: click **Sleep Spindle Detection**. To reuse features calculated earlier, select them with **load** first.
5. **Result Table** tab: click **Save to Excel** to export the table to Excel.

If no output folder is chosen, files are written to the current folder. Intermediate data are saved in `Preproc/` under the current folder.

## Output

One PNG per N2 epoch (EEG with detected spindles in red, SI, SR and TE), and a table:

| Column | Meaning |
|---|---|
| N2 epoch | Serial number among N2 epochs |
| Recording epoch | Epoch number in the original recording (CSV row) |
| Spindles | Number of spindles in the epoch |
| Start / End in epoch (s) | Start / end in seconds from the start of the epoch |
| Start / End in recording (s) | Start / end in seconds from the start of the recording |

Multiple spindles in one epoch are separated by ` ; `. Feature files made with earlier versions can still be loaded, but the recording epoch number and recording time will be empty.

## Method

1. Low-pass filter the EEG at 60 Hz and extract the N2 epochs.
2. Apply the synchrosqueezed wavelet transform to each epoch.
3. Calculate nine features in 0.5 s windows moved by 0.25 s: max, median and mean of the sigma index (SI) and sigma ratio (SR), log-transformed, and mean, median and standard deviation of the Teager energy (TE).
4. Classify each window with RUSBoost. A window is positive when its share of the spindle score exceeds 0.7 (`Models.Threshold`).
5. Treat each run of consecutive positive windows as one spindle, and remove 0.125 s from both ends. A training window is labeled as a spindle when at least 75% of it is covered, so a run is longer than the spindle itself.

**A single positive window is reported as a spindle of 0.25 s, which is shorter than the 0.5 s minimum of the AASM definition.** Use the results for the number and density of spindles, not for their duration.

The first and last 1 s of each epoch are not analyzed.

## Differences from the paper

The implementation differs from the description in [1] as follows:

| | Paper [1] | This repository |
|---|---|---|
| TE features | max, median, mean | mean, median, standard deviation |
| TE formula | s(t)² − s(t−1)s(t+1) | s(t)² − s(t−1)s(t) |
| SI, SR | no log transform described | log-transformed |
| Spindle criterion | two successive positive windows, > 0.5 s | one positive window, threshold 0.7 |
| Bundled model | – | 100 trees (at most 50 splits, learning rate 0.1), trained on 10,000 spindle and 70,000 non-spindle windows |

The feature definitions are kept as they are because the bundled model expects them. **If you change them, retrain the model.**

## Performance of the bundled model

The classifier and its threshold were selected on MASS-C1 features only, then tested on the DREAMS Sleep Spindles Database [3], which was not used to train the classifier.

| Reference | Sensitivity | PPV | F-measure |
|---|---|---|---|
| Both experts (main result) | 64% | 70% | 0.67 |
| Expert 1 | 47% | 80% | 0.59 |
| Expert 2 | 56% | 75% | 0.64 |

- **Data:** excerpts 1–6 (those scored by two experts), stage N2, first 1000 s of each excerpt because expert 1's scoring stops there. The main result covers 149 reference spindles: TP 96, FN 53, FP 42.
- **Matching:** one-to-one, intersection over union > 0.20, as in [1].
- **Between experts:** with the same data and matching, F = 0.71.
- **Settings:** 20 s epochs. Two excerpts recorded at 50 and 100 Hz were resampled to 200 Hz. Four excerpts use CZ-A1 instead of C3-A1.

The rule for turning windows into spindles was designed after looking at DREAMS, so these values may be somewhat optimistic. Choosing the settings on five recordings and testing on the sixth, for each recording in turn, gave the same F-measure (0.67).

About one third of the spindles are missed. F ranged from 0.55 to 0.74 between recordings, so check the results visually before using them. This is a small dataset of six recordings.

## Batch processing and training

`SST_RUS_GUI.m` processes all EDF files in a folder, **trains a new model**, and uses it for detection. Run it from a folder placed next to `EDF/`, `SleepStage/` and `FeatureMatrix_learn/`, with this repository on the MATLAB path. It overwrites `../Model/models.mat`.

`FeatureMatrix_learn/` must contain MAT files with `Features`, `SubData`, `targets` and `SubIndex`. The training data and the code that creates `targets` are not included. The model is saved without the training data. The script skips the 3rd and 4th files in this folder.

## Training data

The bundled model was trained on features extracted from the Montreal Archive of Sleep Studies, cohort 1 (MASS-C1) [2]. `Model/models.mat` contains only the trained trees, not the features or labels.

MASS recordings are not distributed here. To obtain them, apply to the [MASS team](http://www.ceams-carsm.ca/en/MASS); approval from your local research ethics board is required. MASS is needed only to retrain the model or reproduce the paper, not to use the app.

## Building the standalone app

MATLAB Compiler is required. Run this in the repository folder, on the operating system you are building for:

```matlab
compiler.build.standaloneApplication('SpindleAPP.mlapp', ...
    'AdditionalFiles', {'Model','left.png','Right.png'}, ...
    'OutputDir', fullfile('..','SpindleAPP_standalone'))
```

The standalone app uses the folder `SpindleAPP` in the user's home folder as its working folder. Intermediate data, and output for which no folder is chosen, are saved there.

## Main files

| File | Role |
|---|---|
| `SpindleAPP.mlapp` | GUI |
| `SST_RUS_GUI.m` | Batch processing and training |
| `readEDF.m`, `ConvertEDF.m`, `blockEdfLoad.m` | EDF loading |
| `readSleep.m`, `splitData.m` | Sleep stages, N2 epoch extraction |
| `computeSSTcoef.m`, `SST_coeff.m`, `FeatureExtraction.m` | Time-frequency analysis and features |
| `countWindows.m` | Number of windows per epoch |
| `predictWindows.m` | Classification of windows |
| `Label2Duration_Y.m`, `Calc_ConsufionMat.m` | Window labels to spindle intervals, table and figures |
| `Model/models.mat` | Trained model |

`blockEdfLoad.m` is by Dennis A. Dean, II (Brigham and Women's Hospital); see the notice in the file.

## License

[MIT License](LICENSE), except `blockEdfLoad.m`, which is third-party code under the notice in that file.

## References

[1] T. Kinoshita, K. Fujiwara, M. Kano, K. Ogawa, Y. Sumi, M. Matsuo, and H. Kadotani, "Sleep Spindle Detection Using RUSBoost and Synchrosqueezed Wavelet Transform," *IEEE Transactions on Neural Systems and Rehabilitation Engineering*, vol. 28, no. 2, pp. 390–398, 2020. https://doi.org/10.1109/TNSRE.2020.2964597

[2] C. O'Reilly, N. Gosselin, J. Carrier, and T. Nielsen, "Montreal Archive of Sleep Studies: an open-access resource for instrument benchmarking and exploratory research," *Journal of Sleep Research*, vol. 23, no. 6, pp. 628–635, 2014. https://doi.org/10.1111/jsr.12169

[3] S. Devuyst, "The DREAMS Databases and Assessment Algorithm," Zenodo. https://doi.org/10.5281/zenodo.2650142. Databases of the University of MONS – TCTS Laboratory (Stéphanie Devuyst, Thierry Dutoit) and Université Libre de Bruxelles – CHU de Charleroi Sleep Laboratory (Myriam Kerkhofs), CC BY-NC-ND 3.0.
