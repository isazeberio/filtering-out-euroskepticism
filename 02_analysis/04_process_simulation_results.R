# Process Simulation Results to Create Difference Summary
#
# This script processes raw simulation outputs from GAMA to calculate how well
# each model configuration matches actual Brexit referendum results.
#
# Process:
# 1. Read all simulation CSV files (288 model variations × 30 replications each)
# 2. Extract final time-step results (day 70 of campaign)
# 3. Calculate voter proportions (Remain/Leave/Undecided)
# 4. Compare to actual referendum results
# 5. Calculate Mean Absolute Difference from referendum results for each model configuration
#
# Input:  - data/simulation_data/*.csv (raw GAMA simulation outputs)
#
# Output: - data/final_summary.xlsx (mean absolute difference for all 288 model configurations)

# Load required packages
library(tidyverse)
library(writexl)

# Referendum reference points ----------------------------------------------

# Actual Brexit referendum results by prototype (from Table 3 in paper)
# Used to calculate absolute difference - how close simulations match reality
REFERENDUM_RESULTS <- list(
  c = c(remain = 54.7, leave = 45.3),  # Contested prototype
  l = c(remain = 39.8, leave = 60.2),  # Leave prototype
  r = c(remain = 69.4, leave = 30.6)   # Remain prototype
)

cat("\n=== REFERENDUM REFERENCE POINTS ===\n")
print(REFERENDUM_RESULTS)

# Function: Parse simulation filename --------------------------------------

parse_filename <- function(filename) {
  # Remove .csv extension
  model_name <- sub("\\.csv$", "", basename(filename))

  # Extract parameters from filename pattern:
  # Example: c_d_sw_oc_h0.7_s0.5.csv
  # c = contested prototype
  # d = direct media (vs i = mediated/indirect)
  # sw = small-world network
  # oc = opinion-change group pressure (vs or = opinion-resistance, off = no pressure)
  # h0.7 = homogeneity threshold
  # s0.5 = similarity threshold

  list(
    model = model_name,
    prototype = case_when(
      grepl("^r_", model_name) ~ "remain",
      grepl("^l_", model_name) ~ "leave",
      grepl("^c_", model_name) ~ "contested",
      TRUE ~ NA_character_
    ),
    media = case_when(
      grepl("^[rlc]_d_", model_name) ~ "direct",
      grepl("^[rlc]_i_", model_name) ~ "mediated",
      TRUE ~ NA_character_
    ),
    group_pressure = case_when(
      grepl("_sw_off_", model_name) ~ "off",
      grepl("_sw_oc_", model_name) ~ "opinion-change",
      grepl("_sw_or_", model_name) ~ "opinion-resistance",
      TRUE ~ NA_character_
    ),
    homogeneity = as.numeric(sub(".*_h([0-9.]+)_.*", "\\1", model_name)),
    similarity = as.numeric(sub(".*_s([0-9.]+).*", "\\1", model_name))
  )
}

# Function: Process one simulation CSV file -------------------------------

process_simulation_file <- function(file_path) {
  cat("Processing:", basename(file_path), "\n")

  # Parse model parameters from filename
  params <- parse_filename(file_path)

  # Read CSV file
  df <- read_csv(file_path, show_col_types = FALSE, progress = FALSE)

  # Add time and experiment identifiers
  # Each agent appears 72 times (71 days: -1 to 70)
  # 30 experiments per model variation
  df <- df %>%
    group_by(name) %>%
    mutate(
      time = (row_number() - 1) %% 72 - 1,
      experiment = (row_number() - 1) %/% 72 + 1
    ) %>%
    filter(experiment <= 30, time != -1) %>%  # Keep only 30 experiments, exclude initialization
    ungroup()

  # Extract ONLY final time-step (day 70) for each experiment
  final_state <- df %>%
    filter(time == 70)

  # Calculate vote percentages for each experiment
  voter_summary <- final_state %>%
    group_by(experiment) %>%
    summarise(
      # Calculate percentages of each voter type
      leave_pct = mean(voter_type == "leave") * 100,
      remain_pct = mean(voter_type == "remain") * 100,
      undecided_pct = mean(voter_type == "undecided") * 100,

      # Calculate percentages EXCLUDING undecided (for comparison to referendum)
      total_decided = sum(voter_type != "undecided"),
      leave_pct_ref = sum(voter_type == "leave") / total_decided * 100,
      remain_pct_ref = sum(voter_type == "remain") / total_decided * 100,
      .groups = "drop"
    )

  # Compare to actual referendum results
  # Get reference point based on prototype
  model_letter <- substr(params$model, 1, 1)
  ref_leave <- REFERENDUM_RESULTS[[model_letter]]["leave"]

  # Calculate absolute difference (note: despite variable name, this is sqrt of squared diff)
  # This matches the original paper methodology
  voter_summary <- voter_summary %>%
    mutate(
      leave_diff_sq = sqrt((leave_pct_ref - ref_leave)^2),
      model = params$model,
      prototype = params$prototype,
      media = params$media,
      group_pressure = params$group_pressure,
      homogeneity = params$homogeneity,
      similarity = params$similarity
    )

  # Calculate mean absolute difference across all 30 experiments
  # (variable named mse_ref for historical reasons, but it's actually mean absolute difference)
  mse_summary <- voter_summary %>%
    summarise(
      model = first(model),
      prototype = first(prototype),
      media = first(media),
      group_pressure = first(group_pressure),
      homogeneity = first(homogeneity),
      similarity = first(similarity),
      mse_ref = mean(leave_diff_sq, na.rm = TRUE)
    )

  return(mse_summary)
}

# Main processing ----------------------------------------------------------

cat("\n=== FINDING SIMULATION FILES ===\n")

# Get all simulation CSV files (exclude backup files)
simulation_files <- list.files(
  "data/simulation_data",
  pattern = "^[clr]_.*\\.csv$",  # Files starting with c_, l_, or r_
  full.names = TRUE
)

cat("Found", length(simulation_files), "simulation files\n")

# Process all files
cat("\n=== PROCESSING SIMULATIONS ===\n")
all_results <- map_df(simulation_files, process_simulation_file)

cat("\n=== PROCESSING COMPLETE ===\n")
cat("Total model configurations:", nrow(all_results), "\n")

# Check distribution across parameters
cat("\nDistribution by prototype:\n")
print(table(all_results$prototype))
cat("\nDistribution by media:\n")
print(table(all_results$media))
cat("\nDistribution by group pressure:\n")
print(table(all_results$group_pressure))

# Save results -------------------------------------------------------------

# Save to Excel file
write_xlsx(all_results, "data/final_summary.xlsx")

cat("\n=== RESULTS SAVED ===\n")
cat("File: data/final_summary.xlsx\n")
cat("\nThis file is used as input for 05_create_tornado_plots.R\n")
cat("which creates Figure 6 and Table 4 in the paper\n")

# Display summary statistics
cat("\n=== DIFFERENCE SUMMARY STATISTICS ===\n")
mse_stats <- all_results %>%
  group_by(prototype) %>%
  summarise(
    min_mse = min(mse_ref),
    mean_mse = mean(mse_ref),
    max_mse = max(mse_ref),
    .groups = "drop"
  )
print(mse_stats)

# Find best-performing configuration for each prototype
cat("\n=== BEST CONFIGURATIONS (LOWEST DIFFERENCE) ===\n")
best_configs <- all_results %>%
  group_by(prototype) %>%
  slice_min(mse_ref, n = 1) %>%
  select(prototype, media, group_pressure, homogeneity, similarity, mse_ref)
print(best_configs)

