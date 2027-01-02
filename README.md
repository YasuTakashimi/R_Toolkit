<h1>
<picture>
<source media="(prefers-color-scheme: dark)" srcset="docs/images/MacaroniStat_banner_dark.png">
<img src="docs/images/MacaroniStat_banner.png" alt="MacaroniStat: directional statistics for macaroni-like objects in nature" width="816">
</picture>
</h1>

[![ImageJ Macro](https://img.shields.io/badge/ImageJ_Macro-1F5C4E)](scripts/) [![Release](https://img.shields.io/github/v/release/YasuTakashimi/MacaroniStat?include_prereleases&color=5F5F5F)](https://github.com/YasuTakashimi/MacaroniStat/releases) [![License: MIT](https://img.shields.io/badge/License-MIT-5F5F5F)](LICENSE) [![Example](https://img.shields.io/badge/Example-known_answers-1F5C4E)](example/README.md)

*[日本語版はこちら / Japanese version here](README_ja.md)*

> **Beta version (0.1.0-beta).** Results, file names and settings may change. Please check your results carefully.

MacaroniStat is a set of three ImageJ / Fiji macros. It measures the preferred orientation of elongated, curved objects in a black-and-white image: trace fossils, burrows, and other macaroni-shaped things.

The name combines *macaroni* and *statistics*. It is a tribute to the trace fossil *Macaronichnus*, the first object this software was made for.

**Version:** 0.1.0-beta (2027)  
**Author:** TAKASHIMIZU, Yasuhiro (Faculty of Education, Niigata University, Japan)  
**License:** MIT License

<img src="docs/images/example_classes.png" alt="Example image after MS2_Measure. Each object is coloured by its class, and its centreline is drawn in black." width="700">

## Statement of Need

Trace fossils such as *Macaronichnus* are curved, so one object has no single direction. Cutting objects into short segments gives many directions, but segments of the same object are not independent, and a test that counts them as independent gives P values that are too small.

MacaroniStat follows each object along its centreline and counts **each object as one vote**. It gives the mean direction with a 95 % confidence interval, the orientation strength R and a Rayleigh test. All choices (threshold, scale, settings) are saved in text files, so that the analysis can be repeated.

The input is a **binary image**. MacaroniStat does not find objects in photographs; trace or segment them first.

## Requirements

- [Fiji](https://fiji.sc/), or ImageJ 1.53t or later
- No plugins are needed

## Quick Start

1. Download this repository (**Code > Download ZIP**) and unzip it.
2. In Fiji, choose **Plugins > Macros > Run...** and open `scripts/MS1_Clean.ijm`.
3. Select the folder `example/input_MacaroniStat` and follow the dialogs.
4. Run `MS2_Measure.ijm` and `MS3_Stat.ijm` in the same way, with the same folder.

The example is an artificial image whose true directions are known, so you can check your answer. The values to enter and the accepted differences are in [example/README.md](example/README.md).

## The Three Macros

Run them in the order of their numbers. MS stands for MacaroniStat.

| Macro | What it does | Main output | In the kitchen |
|---|---|---|---|
| `MS1_Clean` | Binarization, scale, removal of scale bar and text, reference direction | `*_clean.tif`, `*_MS1_params.txt` | Prepare the ingredients |
| `MS2_Measure` | Centreline, length, width and class of each object | `*_MS2_objects.csv`, `*_classes_preview.png` | Check the core of the pasta |
| `MS3_Stat` | Directional statistics and rose diagram | `*_MS3_summary.txt`, `*_MS3_rose.png`, `*_MS3_traces.csv` | Serve it with rosé sauce |

## Documentation

| File | Contents |
|---|---|
| [docs/01_Getting_Started.md](docs/01_Getting_Started.md) | Preparing an image and a first analysis |
| [docs/02_Manual.md](docs/02_Manual.md) | Dialogs, settings and output files of each macro |
| [docs/03_Folder_Structure.md](docs/03_Folder_Structure.md) | Folders, file names and forbidden characters |
| [docs/04_Formulas_and_Limitations.md](docs/04_Formulas_and_Limitations.md) | Formulas, tests, known limitations and references |
| [example/README.md](example/README.md) | Example with known answers |

## Verification Status (0.1.0-beta, January 2027)

- **Fiji on Windows:** the author ran the three macros by hand on the example image. The classes agreed with the expected results, and the mean direction (20.3 deg), R (0.541) and mean width (4.03 mm) were within the accepted differences.
- **Automatic tests (ImageJ 1.54p, Linux):** the three macros were run from start to end on the example image, with the dialogs answered by a script. The results agreed with the true values.
- **Not yet checked:** sample names with non-English characters on Windows (they worked on Linux), and macOS.

## Citation

Please cite this software as given in [CITATION.cff](CITATION.cff), and state the version you used.

## License

MIT License. See [LICENSE](LICENSE).

## Acknowledgements

The author decided the aim, the methods to adopt and the design of this software. AI (Claude, Anthropic) was used to assist with coding and documentation, to propose methods, to make artificial test images and to run the verification tests on Linux. The author ran the verification test on Windows.

## Support and Feedback

Please use [GitHub Issues](https://github.com/YasuTakashimi/MacaroniStat/issues).
