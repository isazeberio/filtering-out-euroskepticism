# Filtering out Euroskepticism

Replication materials for:

> Zeberio, I., Kuhn, T., & Ucar, I. (2026). Filtering out Euroskepticism: Media influence and interpersonal communication in an agent-based model of Brexit opinion dynamics. *European Union Politics*. [https://doi.org/10.1177/14651165261424664](https://doi.org/10.1177/14651165261424664)

The paper uses a data-driven agent-based model, built in [GAMA](https://gama-platform.org/), to simulate how London voters updated their Brexit vote intentions during the 70-day 2016 referendum campaign. Each day, 2,500 agents in a small-world network read newspapers (media exposure) and talk to their neighbours (interpersonal communication). The model tests whether the discussion network filters the effect of Euroskeptic media. Agents are initialised with data from the British Election Study (BES), for three borough prototypes: Remain, Leave and contested.

<p align="center">
  <img src="img/london_map.png" alt="Map of London boroughs coloured by the share intending to vote Remain before the campaign" width="650">
</p>
<p align="center"><em>Pre-campaign intention to vote Remain by London borough (BES wave 7). Figure 3 in the paper.</em></p>

## Repository structure

```
├── 01_simulation/       # GAMA models, one per borough prototype
├── 02_analysis/         # R and Python scripts for data processing, tables and figures
├── data/                # Input data (see "Data" below)
│   └── simulation_data/ # Place the 288 simulation files from Zenodo here
├── output/
│   ├── figures/         # Figures as they appear in the paper
│   └── tables/          # Tables as they appear in the paper
├── img/                 # Image for this README
└── requirements.txt     # Python dependencies
```

## Data

**Included in this repository**

| File | Content |
|---|---|
| `data/bes-london.csv` | Processed BES data for London respondents (output of `01_process_bes_data.R`) |
| `data/EU-referendum-result-data.xls` | Official referendum results by local authority (Electoral Commission) |
| `data/london_boroughs.geojson` | London borough boundaries |
| `data/final_summary.xlsx` | MSE of all 288 model configurations (input for the tornado plots) |
| `data/tornado_mse_summary.csv` | Baseline MSE by prototype |
| `data/df-total-variance.csv` | Opinion variance across all models (output of `Full_Reader.py`) |

**Not included, download separately**

1. **Simulation output (288 CSV files).** These are too large for GitHub and are archived on Zenodo: [doi:10.5281/zenodo.18391994](https://zenodo.org/records/18391994). Download them into `data/simulation_data/`. They are only needed for `04_process_simulation_results.R`, `Data_Reader.py` and `Full_Reader.py`.
2. **Raw British Election Study files.** Download from the [British Election Study](https://www.britishelectionstudy.com/) website (2014–2023 Internet Panel) and place them in `data/`:
   - `BES2015_W7_v25.0.sav` (wave 7, before the campaign)
   - `BES2015_W8_v25.0.sav` (wave 8, during the campaign)
   - `BES2015_W9_v24.0.sav` (wave 9, after the referendum)

   These are only needed for `01_process_bes_data.R`; the processed file `data/bes-london.csv` is already included.

## Running the agent-based model in GAMA

The models were developed and run in **GAMA 1.9.3**. They need no input files: the initial opinion distributions and newspaper readership shares from the BES are written into each model.

1. **Install GAMA.** Download GAMA 1.9.3 (the version that includes the JDK) from the [GAMA website](https://gama-platform.org/download) and open it. Choose any folder as your workspace when asked.
2. **Import the models.** In the *Models* panel on the left, right-click **User models → Import…** and select the `01_simulation` folder. Alternatively, drag the three `.gaml` files into *User models*.
3. **Open a prototype.** Double-click one of the models:
   - `remain_prototype.gaml`: Remain-leaning boroughs
   - `leave_prototype.gaml`: Leave-leaning boroughs
   - `contested_prototype.gaml`: contested boroughs
4. **Run it.** Click the green **campaign** button at the top of the editor to launch the experiment, then press ▶ to run it. The display shows the network of agents. Use the **Layout graph** command to change the layout. One cycle is one day, and the campaign ends after 70 days.

### Reproducing a model configuration

The paper reports 288 configurations: 3 prototypes × 2 media mechanisms × 3 group-pressure mechanisms × 4 homogeneity thresholds × 4 similarity thresholds, each run 30 times. To run one configuration:

1. In the `global` block, set `homogeneous_limit` (0.0, 0.4, 0.7 or 1.0) and `similarity_limit` (0.0, 0.3, 0.5 or 1.0).
2. Choose the mechanisms by commenting reflexes in or out in the `node_agent` species. By default the models use **mediated** media effects (`reflex media`) and **opinion resistance** (`reflex group_pressure_opinion_resistance`).
   - Direct media effects: comment out `reflex media` and uncomment `reflex media_direct`.
   - Opinion change: comment out `reflex group_pressure_opinion_resistance` and uncomment `reflex group_pressure_opinion_change`.
   - No group pressure: comment out both group-pressure reflexes.
3. To save the results, uncomment the `save_full` reflex in the `campaign` experiment. Create an `output/` folder in your GAMA workspace, and set the file name following this convention:

   ```
   [prototype]_[media]_[network]_[pressure]_h[homogeneity]_s[similarity].csv
   prototype: c = contested, l = leave, r = remain
   media:     d = direct, i = mediated
   network:   sw = small-world
   pressure:  oc = opinion change, or = opinion resistance, off = no group pressure
   ```

   For example, `l_i_sw_or_h0.0_s0.0.csv` is the Leave prototype with mediated media effects, a small-world network, opinion resistance, and both thresholds at 0.

## Running the analysis

Run all R scripts from the repository root, in this order. Each step can be run on its own using the files already provided.

| Step | Script | Produces |
|---|---|---|
| 1 | `02_analysis/01_process_bes_data.R` | `data/bes-london.csv` (needs the raw BES files) |
| 2 | `02_analysis/02_create_tables.R` | Table 1 and Table 3 in `output/tables/` |
| 3 | `02_analysis/03_create_maps.R` | Figure 3: `london_map_color.pdf` and `london_map_bw.pdf` |
| 4 | `02_analysis/04_process_simulation_results.R` | `data/final_summary.xlsx` (optional; needs the Zenodo files) |
| 5 | `02_analysis/05_create_tornado_plots.R` | Figure 6 (`tornado_plot.pdf`) and Table 4 (`table4_regression_results.tex`) |
| 6 | `02_analysis/Data_Reader.py` | Figure 4: variance convergence for one model (needs the Zenodo files) |
| 7 | `02_analysis/Full_Reader.py` | Figure 5: variance across all models (needs the Zenodo files) |

Table 2 (model parameters) and Table 5 in the online appendix were written by hand. Figures 1 and 2 are conceptual diagrams.

## Requirements

- **GAMA** 1.9.3
- **R** 4.0 or later, with the packages `tidyverse`, `haven`, `sf`, `readxl`, `writexl`, `tornado`, `cowplot` and `stargazer`:

  ```r
  install.packages(c("tidyverse", "haven", "sf", "readxl", "writexl", "tornado", "cowplot", "stargazer"))
  ```

- **Python** 3.7 or later, for the variance scripts:

  ```bash
  pip install -r requirements.txt
  ```

## Citation

If you use this code or data, please cite the article:

```bibtex
@article{zeberio2026filtering,
  title   = {Filtering out Euroskepticism: Media influence and interpersonal communication in an agent-based model of Brexit opinion dynamics},
  author  = {Zeberio, Isabela and Kuhn, Theresa and Ucar, I{\~n}aki},
  journal = {European Union Politics},
  year    = {2026},
  doi     = {10.1177/14651165261424664}
}
```

An earlier version of this model was developed for my master's thesis in Computational Social Science at Universidad Carlos III de Madrid: [gama-abm-tfm](https://github.com/isazeberio/gama-abm-tfm).

## Contact

Isabela Zeberio, University of Amsterdam · [i.zeberioaguerrevere@uva.nl](mailto:i.zeberioaguerrevere@uva.nl) · [isazeberio.github.io](https://isazeberio.github.io/)
