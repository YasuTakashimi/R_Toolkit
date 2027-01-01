# Citation, License, and Support

*[日本語版はこちら / Japanese version here](10_Citation_License_ja.md)*
*[← Back to the overall guide](00_README.md)*

This page summarizes how to cite R_Toolkit, the license, and the support channel.

---

## 1. Citation

### Citing the paper

When publishing research that uses R_Toolkit, please cite the following paper, which proposed the definition of roundness *R*.

> Takashimizu, Y. & Iiyoshi, M., 2016,
> New parameter of roundness *R*: circularity corrected by aspect ratio.
> *Progress in Earth and Planetary Science*, **3**, 2, pp. 1–16.
> DOI: [10.1186/s40645-015-0078-x](https://doi.org/10.1186/s40645-015-0078-x)

### Citing the software

To cite the software itself, please use the Zenodo DOI below, which covers all versions, and state the version you used (e.g., v2.1).

> DOI: [10.5281/zenodo.20316299](https://doi.org/10.5281/zenodo.20316299)

### Writing the Methods section of a paper

The information needed for the Methods section is saved automatically in the following files. Both include an English draft.

- `Methods_<sample>.txt` (R_Scale / R_Eye): measurement settings, number of images, and number of particles
- `Methods_R_Stat.txt` (R_Stat): how the statistics were calculated, and the version of R

Check the draft against your own work, replace the parts in square brackets, such as `[camera]` and `[lighting]`, and set *R* in italics.

---

## 2. License

R_Toolkit is released under the MIT License.

```
MIT License

Copyright (c) 2026 TAKASHIMIZU, Yasuhiro, Niigata University

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

The MIT License is a permissive license that lets anyone freely use, modify, and redistribute the software, as long as the copyright notice and license text are retained.

---

## 3. AI Usage Disclosure

The author carried out the scientific design of this software and decided which methods to adopt. AI (Claude, Anthropic) was used to assist with coding and documentation, and also to propose the binarization step for translucent particles, to run verification tests, and to find bugs and propose fixes. The author reviewed the results and also tested the macros and the R scripts on a Windows system.

---

## 4. Support & Feedback

For bug reports, questions, or improvement suggestions, please open an Issue on GitHub.

→ [https://github.com/YasuTakashimi/R_Toolkit/issues](https://github.com/YasuTakashimi/R_Toolkit/issues)

When reporting a bug, including the following where possible helps make the response smoother:

- Error message (if any)
- Steps to reproduce
- ImageJ/Fiji version, or R/RStudio version
- Sample image or input CSV (if possible)

---

*Back to the documentation entry point: [00_README.md](00_README.md)*
