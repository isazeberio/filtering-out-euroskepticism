# Create London Maps of Brexit Vote Intentions
#
# This script creates two versions of the London borough map showing
# pre-referendum vote intentions:
# 1. Color version: Red-to-blue gradient (for presentations/digital)
# 2. Black & white version: Grayscale gradient (for print)
#
# Input:  - data/bes-london.csv (processed BES data)
#         - data/london_boroughs.geojson (London borough boundaries)
#
# Output: - output/figures/london_map_color.pdf
#         - output/figures/london_map_bw.pdf

# Load required packages
library(tidyverse)
library(sf)
library(ggplot2)

# Load processed BES London data
bes_london <- read_csv("data/bes-london.csv")

# Calculate vote proportions by borough -----------------------------------

# Calculate Remain and Leave vote counts by borough
vote_by_borough <- bes_london %>%
  group_by(oslaua) %>%
  summarise(
    remain = sum(euRefVote == "Stay/remain in the EU", na.rm = TRUE),
    leave = sum(euRefVote == "Leave the EU", na.rm = TRUE),
    .groups = "drop"
  )

# Calculate proportion voting Remain (0 to 1 scale)
vote_by_borough$remain_proportion <- vote_by_borough$remain /
  (vote_by_borough$remain + vote_by_borough$leave)

# Load and merge map data --------------------------------------------------

# Load London borough boundaries (GeoJSON format)
london_map <- read_sf("data/london_boroughs.geojson")

# Merge vote data with geographic boundaries
# Match borough names between datasets
london_data <- merge(
  x = london_map,
  y = vote_by_borough,
  by.x = "name",
  by.y = "oslaua"
)

# Create color map ---------------------------------------------------------

cat("\nCreating color map...\n")

# Define color palette: Red (Leave) to Blue (Remain)
# Colors represent: Leave (red) → Neutral (beige) → Remain (blue)
map_color <- ggplot(london_data) +
  geom_sf(aes(fill = remain_proportion), color = "white", linewidth = 0.3) +
  scale_fill_gradientn(
    colors = c("#9c2830", "#d9e2ca", "#35697f"),  # Red → Beige → Blue
    values = c(0, 0.35, 0.5, 1.0),                 # Color transition points
    name = "Proportion Intending\nto Vote Remain",
    labels = scales::percent_format(accuracy = 1)
  ) +
  coord_sf(expand = TRUE) +  # Ensure map doesn't get clipped
  theme_void() +
  theme(
    legend.position = "bottom",
    legend.title = element_text(size = 10, vjust = 0.85),
    legend.text = element_text(size = 9),
    legend.direction = "horizontal",
    legend.key.width = unit(2, "cm"),
    legend.key.height = unit(0.4, "cm"),
    plot.margin = margin(10, 10, 10, 10)  # Add margins to prevent cutoff
  )
  # + labs(title = "London Brexit Vote Intentions by Borough (Pre-Campaign)")

# Display map
print(map_color)

# Save color map
ggsave(
  "output/figures/london_map_color.pdf",
  plot = map_color,
  width = 10,
  height = 8,
  units = "in",
  dpi = 300
)

cat("Color map saved to: output/figures/london_map_color.pdf\n")

# Create black & white map -------------------------------------------------

cat("\nCreating black & white map...\n")

# Grayscale map with strong contrast using binned gradient
# Creates distinct shading levels that are easy to distinguish in print
map_bw <- ggplot(london_data) +
  geom_sf(aes(fill = remain_proportion), color = "black", linewidth = 0.3) +
  scale_fill_stepsn(
    colors = c("white", "gray85", "gray70", "gray55", "gray40", "gray25", "gray10"),
    values = c(0, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1.0),
    breaks = c(0.3, 0.4, 0.5, 0.6, 0.7, 0.8),
    name = "Proportion Intending\nto Vote Remain",
    labels = scales::percent_format(accuracy = 1)
  ) +
  coord_sf(expand = TRUE) +  # Ensure map doesn't get clipped
  theme_void() +
  theme(
    legend.position = "bottom",
    legend.title = element_text(size = 10, vjust = 0.85),
    legend.text = element_text(size = 9),
    legend.direction = "horizontal",
    legend.key.width = unit(2, "cm"),
    legend.key.height = unit(0.4, "cm"),
    plot.margin = margin(10, 10, 10, 10)  # Add margins to prevent cutoff
  )
  #+labs(title = "London Brexit Vote Intentions by Borough (Pre-Campaign)")

# Display map
print(map_bw)

# Save black & white map
ggsave(
  "output/figures/london_map_bw.pdf",
  plot = map_bw,
  width = 10,
  height = 8,
  units = "in",
  dpi = 300
)

cat("Black & white map saved to: output/figures/london_map_bw.pdf\n")

# Summary statistics -------------------------------------------------------

cat("\n=== VOTE INTENTION SUMMARY ===\n")
cat("Borough with highest Remain intention:",
    london_data$name[which.max(london_data$remain_proportion)],
    paste0("(", round(max(london_data$remain_proportion, na.rm = TRUE) * 100, 1), "%)"), "\n")
cat("Borough with lowest Remain intention:",
    london_data$name[which.min(london_data$remain_proportion)],
    paste0("(", round(min(london_data$remain_proportion, na.rm = TRUE) * 100, 1), "%)"), "\n")
cat("Average Remain intention across London:",
    paste0(round(mean(london_data$remain_proportion, na.rm = TRUE) * 100, 1), "%"), "\n")

cat("\n=== Maps Created Successfully ===\n")
