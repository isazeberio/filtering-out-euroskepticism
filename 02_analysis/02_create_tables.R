# Create Tables for Brexit Analysis
#
# This script creates summary tables analyzing Brexit vote intentions by:
# - London borough
# - Borough classification (Remain/Leave/Contested prototypes)
# - Newspaper readership patterns
# - Most important issues
#
# Input:  - data/bes-london.csv (processed BES data)
#         - data/EU-referendum-result-data.xls (actual referendum results)
#
# Output: - Tables displayed in console and saved to output/tables/

# Load required packages
library(tidyverse)

# Load processed BES London data
bes_london <- read_csv("data/bes-london.csv")

cat("\n=== OVERALL VOTE INTENTION ===\n")

# Overall vote intention percentages
bes_london %>%
  count(euRefVote) %>%
  mutate(Percentage = round(n/sum(n) * 100, 2)) %>%
  select(Level = euRefVote, n, Percentage) %>%
  drop_na() %>%
  print()

# Vote intention by borough -----------------------------------------------

cat("\n=== VOTE INTENTION BY BOROUGH ===\n")

# Calculate vote percentages for each borough
london_pct <- bes_london %>%
  mutate(euRefVote = ifelse(euRefVote %in% c(NA, "I would/will not vote"), "Undecided", as.character(euRefVote))) %>%
  group_by(Borough = oslaua,
           RefVote = factor(euRefVote, levels = c("Stay/remain in the EU", "Leave the EU", "Undecided"))) %>%
  summarise(count = n(), .groups = "drop_last") %>%
  arrange(Borough, desc(count)) %>%
  mutate(total_count = sum(count),
         pct_remain = ifelse(RefVote == "Stay/remain in the EU", count / total_count * 100, 0),
         pct_leave = ifelse(RefVote == "Leave the EU", count / total_count * 100, 0),
         pct_undecided = ifelse(RefVote == "Undecided", count / total_count * 100, 0)) %>%
  summarise(pct_remain = round(sum(pct_remain), 2),
            pct_leave = round(sum(pct_leave), 2),
            pct_undecided = round(sum(pct_undecided), 2)) %>%
  ungroup()

print(london_pct)

# Borough classification into prototypes -----------------------------------

# Classify boroughs into scenarios based on vote intention
# Contested: Difference between Remain/Leave < 10 percentage points
# Leave: Leave > Remain
# Remain: Otherwise
london_pct <- london_pct %>%
  mutate(scenario = case_when(
    pct_leave > pct_remain ~ "Leave",
    pct_remain > pct_leave & abs(pct_leave - pct_remain) < 10 | pct_remain == pct_leave ~ "Contested",
    TRUE ~ "Remain"
  )) %>%
  ungroup()

cat("\n=== BOROUGH CLASSIFICATION ===\n")
london_pct %>%
  arrange(scenario, Borough) %>%
  print(n = 33)

# Prototype averages -------------------------------------------------------

# Calculate average vote intentions for each prototype scenario
# These averages are used as initial conditions in the GAMA simulations
prototypes <- london_pct %>%
  group_by(scenario) %>%
  dplyr::summarize(
    avg_remain = round(mean(pct_remain), 2),
    avg_leave = round(mean(pct_leave), 2),
    avg_undecided = round(mean(pct_undecided), 2),
    n = n(),
    boroughs = paste(Borough, collapse = ", ")
  )

cat("\n=== PROTOTYPE AVERAGES (FOR SIMULATION) ===\n")
print(prototypes)

# Table 1: Initialization values -------------------------------------------
# Create formatted table showing initial opinion distributions for each prototype
# This table provides the starting conditions for agent-based simulations

table1_initialization <- london_pct %>%
  group_by(scenario) %>%
  dplyr::summarize(
    n_boroughs = n(),
    pct_remain = round(mean(pct_remain), 2),
    pct_leave = round(mean(pct_leave), 2),
    pct_undecided = round(mean(pct_undecided), 2)
  ) %>%
  arrange(factor(scenario, levels = c("Leave", "Remain", "Contested")))

cat("\n=== TABLE 1: INITIALIZATION VALUES ===\n")
print(table1_initialization)

# Save as CSV for LaTeX import
write_csv(table1_initialization, "output/tables/table1_initialization_values.csv")

# Actual referendum results ------------------------------------------------

cat("\n=== ACTUAL REFERENDUM RESULTS ===\n")

# Load actual referendum results
ref_results <- read_csv("data/EU-referendum-result-data.xls") %>%
  filter(Region == "London")

# Assign boroughs to prototype scenarios (using same classification as vote intention)
ref_results <- ref_results %>%
  mutate(scenario = case_when(
    Area %in% c("Barnet", "Croydon", "Enfield", "Harrow", "Hounslow",
                "Kingston upon Thames", "Newham", "Redbridge", "Sutton") ~ "Contested",
    Area %in% c("Barking and Dagenham", "Bexley", "Bromley", "Havering", "Hillingdon") ~ "Leave",
    TRUE ~ "Remain"
  ))

# Table 3: Mean referendum vote shares by prototype -----------------------
# Calculate actual referendum results by prototype
actual_results <- ref_results %>%
  group_by(scenario) %>%
  dplyr::summarize(
    pct_remain = round(mean(Pct_Remain), 2),
    pct_leave = round(mean(Pct_Leave), 2)
  ) %>%
  arrange(factor(scenario, levels = c("Leave", "Remain", "Contested")))

cat("\n=== TABLE 3: REFERENDUM RESULTS BY PROTOTYPE ===\n")
print(actual_results)

# Save as CSV for LaTeX import
write_csv(actual_results, "output/tables/table3_referendum_results.csv")

# Newspaper readership -----------------------------------------------------

cat("\n=== NEWSPAPER READERSHIP ===\n")

# Count readers by newspaper and stance
newspaper_summary <- bes_london %>%
  count(p_paper_read, stance) %>%
  arrange(desc(n)) %>%
  print(n = 20)

# Summary by stance
bes_london %>%
  filter(stance %in% c("Pro-Remain", "Pro-Leave", "None")) %>%
  group_by(stance) %>%
  summarise(count = n()) %>%
  mutate(percentage = round(count / sum(count) * 100, 2)) %>%
  print()

# Most important issues ----------------------------------------------------

cat("\n=== MOST IMPORTANT ISSUES ===\n")

# Count most important issues by vote intention
mii_summary <- bes_london %>%
  group_by(small_mii_cat, p_eurefvote) %>%
  count() %>%
  drop_na() %>%
  arrange(desc(n)) %>%
  print(n = 20)

cat("\n=== Tables Generated Successfully ===\n")
cat("Tables saved to: output/tables/\n\n")
cat("Files created:\n")
cat("  - table1_initialization_values.csv (Prototype initialization values)\n")
cat("  - table3_referendum_results.csv (Actual referendum results by prototype)\n")
