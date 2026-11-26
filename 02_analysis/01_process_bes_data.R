# Process British Election Study Data for London
#
# This script processes raw British Election Study (BES) data files to create
# a clean dataset of London respondents with relevant Brexit-related variables.
#
# Input:  - data/BES2015_W7_v25.0.sav (pre-campaign wave)
#         - data/BES2015_W8_v25.0.sav (during campaign wave)
#         - data/BES2015_W9_v24.0.sav (post-referendum wave)
#
# Output: - data/bes-london.csv (processed London data)

# Load required packages
library(tidyverse)
library(haven)

# Import British Election Study data (SPSS .sav format)
# Wave 7: Pre-referendum campaign (before local elections)
# Wave 8: During EU referendum campaign
# Wave 9: Post-referendum
bes7 <- read_sav("data/BES2015_W7_v25.0.sav")
bes8 <- read_sav("data/BES2015_W8_v25.0.sav")
bes9 <- read_sav("data/BES2015_W9_v24.0.sav")

# Filter to London boroughs only
# oslaua codes 1-33 represent London's 33 boroughs
bes7_london <- bes7 %>% filter(oslaua >= 1 & oslaua <= 33)
bes8_london <- bes8 %>% filter(oslaua >= 1 & oslaua <= 33)
bes9_london <- bes9 %>% filter(oslaua >= 1 & oslaua <= 33)

# Select relevant variables for analysis
# Wave 7 (most complete pre-campaign data)
bes7_london <- bes7_london %>%
  select(
    id, oslaua, partyId, small_mii_cat, euMIISmall, euRefTurnout, euRefVote,
    euRefInterest, britishness, englishness, europeanness, EUIntegrationSelf,
    euUndermineIdentity, infoSourceTV, infoSourcePaper, p_paper_read,
    infoSourceRadio, infoSourceInternet, infoSourcePeople, euSources_1,
    euSources_2, euSources_3, euSources_4, euSources_5, euID, age, pcon,
    p_eurefvote, p_eurefturnout
  )

# Wave 8 (during campaign)
bes8_london <- bes8_london %>%
  select(
    id, oslaua, partyId, small_mii_cat, euMIISmall, euRefTurnout, euRefVote,
    euRefInterest, britishness, englishness, europeanness, EUIntegrationSelf,
    euUndermineIdentity, infoSourceTV, infoSourcePaper, p_paper_read,
    infoSourceRadio, infoSourceInternet, infoSourcePeople, euSources_1,
    euSources_2, euSources_3, euSources_4, euSources_5, euID, age, pcon,
    p_eurefvote, p_eurefturnout
  )

# Wave 9 (post-referendum - fewer variables available)
bes9_london <- bes9_london %>%
  select(
    id, oslaua, partyId, small_mii_cat, euRefVote,
    britishness, englishness, europeanness, EUIntegrationSelf,
    euID, age, pcon, p_eurefvote, p_eurefturnout
  )

# Rename EU information source variables for clarity
bes7_london <- bes7_london %>%
  rename(
    euSourceTV = euSources_1,
    euSourcePaper = euSources_2,
    euSourceRadio = euSources_3,
    euSourceInternet = euSources_4,
    euSourcePeople = euSources_5
  )

bes8_london <- bes8_london %>%
  rename(
    euSourceTV = euSources_1,
    euSourcePaper = euSources_2,
    euSourceRadio = euSources_3,
    euSourceInternet = euSources_4,
    euSourcePeople = euSources_5
  )

# Replace missing value code (9999) with NA
bes7_london[bes7_london == 9999] <- NA
bes8_london[bes8_london == 9999] <- NA
bes9_london[bes9_london == 9999] <- NA

# Convert labeled variables to factors (except ID)
all_variables_bes7 <- colnames(bes7_london)
all_variables_bes8 <- colnames(bes8_london)
all_variables_bes9 <- colnames(bes9_london)

for (variable in all_variables_bes7) {
  if (variable != "id") {
    bes7_london[[variable]] <- as_factor(bes7_london[[variable]])
  }
}

for (variable in all_variables_bes8) {
  if (variable != "id") {
    bes8_london[[variable]] <- as_factor(bes8_london[[variable]])
  }
}

for (variable in all_variables_bes9) {
  if (variable != "id") {
    bes9_london[[variable]] <- as_factor(bes9_london[[variable]])
  }
}

# Convert all factor columns to character to preserve text labels when saving to CSV
bes7_london <- bes7_london %>%
  mutate(across(where(is.factor), as.character))

# Add newspaper stance variable
# Categorize newspapers by their Brexit position based on editorial stance
bes7_london <- bes7_london %>%
  mutate(stance = case_when(
    p_paper_read == "None" ~ "None",
    p_paper_read == "The Guardian" ~ "Pro-Remain",
    p_paper_read == "The Daily Mail / The Scottish Daily Mail" ~ "Pro-Leave",
    p_paper_read == "The Sun" ~ "Pro-Leave",
    p_paper_read == "Other Newspaper" ~ "Unknown",
    p_paper_read == "The Times" ~ "Pro-Remain",
    p_paper_read == "The Daily Telegraph" ~ "Pro-Leave",
    p_paper_read == "Other local daily morning newspaper" ~ "Unknown",
    p_paper_read == "The Mirror / Daily Record" ~ "Pro-Remain",
    p_paper_read == "The Independent" ~ "Pro-Remain",
    p_paper_read == "The Financial Times" ~ "Pro-Remain",
    p_paper_read == "The Express" ~ "Pro-Leave",
    is.na(p_paper_read) ~ "Unknown",
    p_paper_read == "The Daily Star / The Daily Star of Scotland" ~ "Pro-Leave",
    p_paper_read == "The Scotsman" ~ "Unknown",
    p_paper_read == "The Herald (Glasgow)" ~ "Unknown",
    p_paper_read == "The Western Mail" ~ "Unknown",
    TRUE ~ "Unknown"
  ))

# Save processed Wave 7 data (primary dataset for pre-campaign analysis)
write_csv(bes7_london, "data/bes-london.csv")

cat("\n=== Data Processing Complete ===\n")
cat("Processed BES data saved to: data/bes-london.csv\n")
cat("Total London respondents (Wave 7):", nrow(bes7_london), "\n")
cat("Total London respondents (Wave 8):", nrow(bes8_london), "\n")
cat("Total London respondents (Wave 9):", nrow(bes9_london), "\n")
