# Formulas, Terminology, and References

*[日本語版はこちら / Japanese version here](08_Formulas_ja.md)*
*[← Back to the overall guide](00_README.md)*

This page summarizes the definitions of terms used in R_Toolkit and the formulas for roundness *R* and grain-size statistics.

> On GitHub, the formulas on this page (`$$ ... $$`) are rendered as mathematics.

---

## 1. Definitions of Terms

| Term | Meaning |
|---|---|
| **R (roundness parameter)** | An indicator of particle roundness obtained by correcting circularity with aspect ratio. The practical upper limit is 0.913 (the maximum circularity obtained from test images); closer to this means more rounded |
| **Circularity (C_I)** | A classical indicator of roundness. 1 for a perfect circle. For elongated particles it takes a lower (underestimated) value |
| **Aspect ratio (AR)** | The ratio of the major to minor axis of the fitted ellipse (major / minor). Closer to 1 is more isotropic; larger is more elongated |
| **Correction factor (C_AR)** | A factor for correcting the underestimation of circularity due to aspect ratio |
| **Sieve class** | A grain-size category from sieve analysis, expressed in phi units |
| **Weight percent (wt_percent)** | The weight proportion (%) of particles in each sieve class |

---

## 2. Formulas for Roundness *R*

The roundness *R* in R_Toolkit is based on the definition of Takashimizu & Iiyoshi (2016).

### Circularity

$$C_I = \frac{4\pi \cdot \text{Area}}{\text{Perimeter}^2}$$

Computed from the area and perimeter. It equals 1 for a perfect circle.

### Aspect Ratio

$$AR_I = \frac{\text{Major}}{\text{Minor}}$$

The ratio of the major axis (Major) to the minor axis (Minor) of the ellipse that best fits the particle.

### Aspect Ratio Correction Factor (6th-degree polynomial)

$$C_{AR} = 0.826261 + 0.337479 AR - 0.335455 AR^2 + 0.103642 AR^3 - 0.0155562 AR^4 + 0.00114582 AR^5 - 0.0000330834 AR^6$$

This 6th-degree polynomial corrects the underestimation of circularity for elongated particles.

### Roundness *R*

$$R = C_I + (0.913 - C_{AR})$$

*R* is the circularity C_I plus the aspect-ratio correction term (0.913 − C_AR).

> Particles in the 0.1–0.9 range of Krumbein (1941) correspond to *R* values of 0.7–0.913 (Takashimizu & Iiyoshi, 2016). Lower values are more angular; values approaching 0.913 are well rounded.

### Relationship between circularity and *R*

The term in parentheses, (0.913 − C_AR), depends only on the aspect ratio. Among particles with the same aspect ratio, therefore, *R* falls by exactly as much as circularity falls. If the imaging and image-processing conditions are also the same, this decrease can be regarded as an increase in the irregularity of the outline, that is, a loss of roundness as expressed by *R*. Note, however, that circularity also falls when the whole particle is constricted or concave, or when the number of pixels or the binarization differs.

### Image size and small variations in the values

Even for a perfect circle, circularity does not reach 1 in a digital image. Takashimizu & Iiyoshi (2016) measured a circle 100 pixels in diameter and ellipses made by compressing it (91 shapes in total), and obtained a maximum circularity of 0.913. This value is used in the formula. The measured value varies slightly with the number of pixels and with how the pixels along the edge are arranged. In our tests, the circularity of a perfect circle was 0.897–0.912 at a diameter of 100 pixels and 0.899–0.903 at 500 pixels (ImageJ 1.47q, used in the 2016 paper, and 1.54g gave the same results). For the same reason, *R* can slightly exceed 0.913. Do not read much into differences of about 0.01 between individual particles; compare samples by the distribution or the median of many particles.

### Comparison with Krumbein's roundness (December 2026)

The particles in the visual chart of Krumbein (1941) (roundness 0.1–0.9, 9 particles each, 81 in total) were measured again with the binarization method of v2.0 and ImageJ 1.54g, using the same images as in the 2016 paper (scanned at 600 dpi and reduced to 300 dpi). Even the smallest particle has a minor axis of 160 pixels. All particles were used; none was excluded.

| Correlation with Krumbein's roundness | Circularity alone | *R* | *R* in the 2016 paper |
|---|---|---|---|
| Individual particles (quadratic regression) | 0.841 (0.792–0.891) | 0.940 (0.923–0.957) | 0.937 |
| Individual particles (linear) | 0.841 (0.791–0.889) | 0.921 (0.900–0.942) | — |
| Means of the 9 classes (quadratic regression) | 0.978 (0.925–0.991) | 0.995 (0.980–0.996) | 0.995 |

Values in parentheses are 95% confidence intervals (4,000 bootstrap samples, resampling particles within each class). The quadratic regression expresses Krumbein's roundness as a second-degree polynomial of circularity or *R*.

<img src="images/Krumbein_comparison.png" alt="Two scatter plots against Krumbein's roundness. With circularity, elongated particles lie to the left of the others. With R, elongated particles overlap with the others and gather near the curve." width="760">

**What the comparison shows**

- For individual particles, *R* correlated more strongly than circularity (difference 0.098 with quadratic regression, 95% confidence interval 0.048–0.150).
- With circularity, elongated particles tend to have lower values than other particles of the same roundness. With *R*, this shift is smaller.

**Points to note**

- For the means of the 9 classes, the difference is not certain (95% confidence interval −0.002 to 0.066).
- *R* still has a weak relationship with the aspect ratio (correlation within classes: 0.26 for *R*, −0.75 for circularity).
- For well-rounded particles, differences in *R* become small. The mean was 0.894 at roundness 0.8 and 0.897 at 0.9.
- The chart is black and white to begin with. This comparison does not test how well the binarization works on photographs (for binarization, see Section 7).

---

## 3. Statistics of *R*

The main statistics computed by R_Stat.R are defined here (see [04_R_Stat.md](04_R_Stat.md) for detailed behavior).

| Statistic | Definition |
|---|---|
| R_mean | Mean of *R* values (sieve-weighted mean for R_Scale) |
| R_sd | Standard deviation of *R* values |
| R_p10–R_p90 | Percentiles (10/25/50/75/90 % from the bottom) |
| R_mode | Representative value of the *R* bin with the most particles |
| R_uniformity | R_p75 / R_p25 (uniformity; closer to 1 means more uniform *R*) |
| R_skewness | Skewness (left-right bias of the distribution) |
| R_kurtosis | Excess kurtosis (peakedness; 0 for a normal distribution) |

Skewness and kurtosis are computed using the standardized value `z = (R - R_mean) / R_sd`.

$$\text{skewness} = \frac{1}{n}\sum z^3, \qquad \text{kurtosis} = \frac{1}{n}\sum z^4 - 3$$

These are the formulas for the R_Eye path. In the R_Scale path, each particle is given a weight $w$:

$$\text{skewness} = \frac{\sum w z^3}{\sum w}, \qquad \text{kurtosis} = \frac{\sum w z^4}{\sum w} - 3$$

---

## 4. Grain-size Statistics (R_Scale path only; Folk & Ward 1957)

For the R_Scale path, grain-size parameters are computed from the sieve analysis data using the graphic method of Folk & Ward (1957).

| Statistic | Meaning |
|---|---|
| Mz_phi | Mean grain size (phi units) |
| sigma_phi | Sorting (phi units) |
| Sk_phi | Skewness (phi units) |
| Kg_phi | Kurtosis (phi units) |
| Mz_mm | Mean grain size (mm units) |
| sigma_mm | Sorting (mm units) |

The graphic method of Folk & Ward (1957) derives grain-size statistics using specific percentiles of the cumulative grain-size curve (phi5, phi16, phi25, phi50, phi75, phi84, phi95). R_Toolkit computes them with the following formulas (phi_n is the phi value at cumulative n%).

### Mean grain size Mz (phi units)

$$Mz = \frac{\phi_{16} + \phi_{50} + \phi_{84}}{3}$$

### Sorting σ (phi units)

$$\sigma = \frac{\phi_{84} - \phi_{16}}{4} + \frac{\phi_{95} - \phi_{5}}{6.6}$$

### Skewness Sk (phi units)

$$Sk = \frac{\phi_{16} + \phi_{84} - 2\phi_{50}}{2(\phi_{84} - \phi_{16})} + \frac{\phi_{5} + \phi_{95} - 2\phi_{50}}{2(\phi_{95} - \phi_{5})}$$

### Kurtosis Kg (phi units)

$$Kg = \frac{\phi_{95} - \phi_{5}}{2.44 (\phi_{75} - \phi_{25})}$$

### Conversion to mm

$$Mz_{mm} = 2^{-Mz}, \qquad \sigma_{mm} = 2^{\sigma}$$

The mean grain size Mz is converted to mm as a geometric mean diameter, and the sorting σ as a dimensionless geometric sorting coefficient (greater than 1; higher means worse sorting).

---

## 5. Grain-size Calculation (R_Scale path only)

For the R_Scale path, the grain size of each particle is computed in mm based on scale calibration (px/mm).

| Output column | Definition |
|---|---|
| D_arith_mm | Arithmetic mean diameter = (Major + Minor) / 2, converted to mm by the scale |
| D_geo_mm | Geometric mean diameter = √(Major × Minor), converted to mm by the scale |
| D_Feret_min_mm | Minimum Feret diameter (mm) |
| D_Feret_max_mm | Maximum Feret diameter (mm) |

---

## 6. Definition of the *R* Bins

The *R* histogram bins are generated **starting from R_MAX = 0.913, the maximum obtained from test images, and stepping down by the bin width**. This pushes the fractional bin to the low-*R* (angular) end and stabilizes statistics such as the mode (see Section 7 of [04_R_Stat.md](04_R_Stat.md)).

---

## 7. Binarization (Midpoint Between the Otsu Level and the Background)

R_Scale / R_Eye separate particles from the background in the following steps. Gray levels run from 0 (black) to 255 (white).

1. **Background gray level:** the most frequent gray level between 128 and 255
2. **Otsu level:** the gray level that separates particles from the background, determined by the method of Otsu (1979)
3. **Threshold:** the midpoint of 1 and 2; pixels at or below it are particles
4. **Outline smoothing:** a 3 × 3 median filter is applied to the binary image to remove roughness of about one pixel

$$T = \text{round}\left(\frac{T_{Otsu} + G_{background}}{2}\right)$$

If T is not below the background gray level (for example, in an image without particles), the Otsu level is used as is. The values are recorded in the Log, for example `Threshold: 155  (Otsu 118, background 191)`.

### Why the Otsu level is not used directly

The Otsu level falls roughly midway between the dark particles and the background. The bright rims of translucent particles are brighter than this level, so they are classified as background and cut away. The outline then becomes jagged, the perimeter too long, and *R* too low. Shifting the threshold toward the background keeps the bright rims.

**The definition of *R* (Section 2) is unchanged from the 2016 paper. Only the binarization has changed.**

### Photographs with an uneven background: "Opaque grains only" (from v2.1)

Because the threshold is shifted toward the background, dark areas within the background, such as dark parts of a cloudy sky, can be classified as particles. If you choose "Opaque grains only" on the "Grain Type" screen, the Otsu level itself is used (T = T_Otsu). Uneven areas of the background are then less likely to be detected, and the outlines are not cut away because opaque particles have no bright rims. The 3 × 3 median filter is applied in the same way.

The two settings were compared on a photograph of 50 pieces of gravel taken against a cloudy sky (Kajikawa River, Niigata, Japan).

| | Standard | Opaque grains only |
|---|---|---|
| Threshold (background gray level: 228) | 172 | 116 |
| Valid particles (actual number: 50) | 45 | 50 |

For the 42 particles not affected by the clouds, the mean difference in *R* between the two settings was 0.0015. **If the background is even, "Standard" is suitable for opaque particles as well.** Do not use "Opaque grains only" for photographs that include translucent particles.

### Verification results (December 2026)

| Test | Otsu only | Current method |
|---|---|---|
| 95 synthetic particles of known shape, opacity 0.5: RMS error of *R* | 0.238 | 0.020 |
| Same, opacity 0.35 | — | 0.046 |
| Beach sample, 18 images: valid particles | 1,370 | 1,452 |
| Same, particles with *R* < 0.7 | 25 | 9 |
| Same, mean *R* (unweighted) | 0.818 | 0.825 |
| Slope sample, 17 images: valid particles | 1,663 | 1,735 |
| Same, mean *R* (unweighted) | 0.787 | 0.793 |

### Notes

- **Results do not match those of earlier versions.** In the beach sample, the major axis became 0.6–1.9% longer, and *R* changed by +0.001 to +0.004 for coarse particles and by +0.02 to +0.03 for fine particles. Before comparing samples, re-process all of them with the same version
- **Values in the 2016 paper are not directly comparable either.** Thresholds were set manually at that time. The definition of *R* and its equations are the same
- **The outlines of very transparent particles may not be extracted correctly.** In a test with synthetic particles, the outlines began to break down at an opacity of about 0.3 or less. This has not been checked with real particles, so inspect the outlines in the binarized PNG
- **It is limited to photographs with a bright background and dark particles**
- Fine debris touching a particle may be included in its outline
- It has not yet been tested on quartz-rich samples

---

## 8. References

The main papers on which R_Toolkit relies.

**Definition of roundness *R*:**
> Takashimizu, Y. & Iiyoshi, M., 2016,
> New parameter of roundness *R*: circularity corrected by aspect ratio.
> *Progress in Earth and Planetary Science*, **3**, 2, pp. 1–16.
> DOI: [10.1186/s40645-015-0078-x](https://doi.org/10.1186/s40645-015-0078-x)

**Grain-size statistics (graphic method):**
> Folk, R. L. & Ward, W. C., 1957,
> Brazos River bar: a study in the significance of grain size parameters.
> *Journal of Sedimentary Petrology*, **27**, pp. 3–26.

**Visual reference for roundness:**
> Krumbein, W. C., 1941,
> Measurement and geological significance of shape and roundness of sedimentary particles.
> *Journal of Sedimentary Petrology*, **11**(2), pp. 64–72.
> DOI: [10.1306/D42690F3-2B26-11D7-8648000102C1865D](https://doi.org/10.1306/D42690F3-2B26-11D7-8648000102C1865D)

**Automatic binarization:**
> Otsu, N., 1979,
> A threshold selection method from gray-level histograms.
> *IEEE Transactions on Systems, Man, and Cybernetics*, **9**(1), pp. 62–66.
> DOI: [10.1109/TSMC.1979.4310076](https://doi.org/10.1109/TSMC.1979.4310076)

> See [10_Citation_License.md](10_Citation_License.md) for details on how to cite.
