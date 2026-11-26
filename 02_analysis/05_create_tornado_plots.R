# Create Tornado Plots and Regression Table for Sensitivity Analysis
#
# This script creates tornado plots showing how different model parameters
# affect the mean absolute difference between simulated and actual Brexit
# referendum results across three prototype scenarios.
#
# Input:  - data/final_summary.xlsx (difference results from all model variations)
#         - data/tornado_mse_summary.csv (baseline difference values per prototype)
#
# Output: - output/figures/tornado_plot.pdf (Figure 6 in paper)
#         - output/tables/table4_regression_results.tex (Table 4 in paper)

# Load required packages
library(readxl)
library(tidyverse)
library(tornado)
library(cowplot)
library(stargazer)

# Load and prepare data ----------------------------------------------------

# Load simulation results with MSE for all parameter combinations
df <- read_excel('data/final_summary.xlsx') %>%
  mutate(
    # Convert categorical variables to factors with proper ordering
    media = factor(media, levels = c("mediated", "direct")),
    group_pressure = factor(group_pressure, levels = c("opinion-change", "opinion-resistance", "off")),
    # Ensure numerical variables are properly typed
    homogeneity = as.numeric(homogeneity),
    similarity = as.numeric(similarity)
  )

# Load baseline MSE values for each prototype
baseline_mse <- read_csv('data/tornado_mse_summary.csv')

cat("\n=== DATA LOADED ===\n")
cat("Total model variations:", nrow(df), "\n")
cat("Prototypes analyzed:", unique(df$prototype), "\n")

# Variable labels ----------------------------------------------------------

# Create dictionary for clean axis labels in plots
dict <- list(
  old = c("group_pressure", "homogeneity", "similarity", "media"),
  new = c("Group Pressure", "Homogeneity", "Similarity", "Media Type")
)

# Color scheme -------------------------------------------------------------

# Academic color scheme - grayscale friendly with high contrast
colors <- list(
  # For continuous variable bars (homogeneity, similarity)
  bars = c("#2c3e50", "#95a5a6"),  # Dark (low values) / Light (high values)

  # For categorical variable points (media, group pressure)
  points = c("#e74c3c",  # Red: Mediated media
             "#3498db",  # Blue: Direct media
             "#f39c12",  # Orange: Opinion change
             "#27ae60",  # Green: Opinion resistance
             "#9b59b6")  # Purple: Group pressure off
)

# Create regression models -------------------------------------------------

# Fit linear regression models for each prototype
# DV: MSE from referendum results
# IVs: Media mechanism, group pressure, homogeneity threshold, similarity threshold

models <- list(
  leave = lm(mse_ref ~ media + group_pressure + homogeneity + similarity,
             data = filter(df, prototype == "leave")),
  remain = lm(mse_ref ~ media + group_pressure + homogeneity + similarity,
              data = filter(df, prototype == "remain")),
  contested = lm(mse_ref ~ media + group_pressure + homogeneity + similarity,
                 data = filter(df, prototype == "contested"))
)

# Display regression results
cat("\n=== REGRESSION RESULTS ===\n")
cat("\nLeave Prototype:\n")
print(summary(models$leave))
cat("\nRemain Prototype:\n")
print(summary(models$remain))
cat("\nContested Prototype:\n")
print(summary(models$contested))

# Generate LaTeX regression table ------------------------------------------

cat("\n=== GENERATING LATEX REGRESSION TABLE ===\n")

# Create LaTeX table using stargazer
# Note: The order is Leave, Remain, Contested to match the paper
stargazer(
  models$leave,
  models$remain,
  models$contested,
  title = "Linear regression coefficients",
  label = "tab:linear_regression",
  column.labels = c("Prototype Leave", "Prototype Remain", "Prototype Contested"),
  dep.var.caption = "Dependent variable:",
  dep.var.labels = "Mean squared difference to reference point",
  covariate.labels = c(
    "Media Direct",
    "Group Pressure Opinion Resistance",
    "Group Pressure Off",
    "Homogeneity",
    "Similarity"
  ),
  align = TRUE,
  type = "latex",
  out = "output/tables/table4_regression_results.tex",
  header = FALSE,
  float = TRUE,
  float.env = "table*",
  table.placement = "!htbp",
  font.size = "normalsize"
)

cat("LaTeX regression table saved to: output/tables/table4_regression_results.tex\n")

# Tornado plot function ----------------------------------------------------

# Function to create individual tornado plot for each prototype
create_tornado_plot <- function(model, title, show_xlabel = FALSE) {
  # Create tornado object (sensitivity analysis visualization)
  torn <- tornado(model, type = "ranges", alpha = 0.10, dict = dict)

  # Create plot
  plot(torn,
       xlabel = if(show_xlabel) "Mean Squared Error from Referendum Results" else "",
       geom_bar_control = list(width = 0.6),
       sensitivity_colors = colors$bars,
       geom_point_control = list(size = 3.5, fill = colors$points, color = colors$points)) +
    # Set consistent y-axis scaling across all plots
    scale_y_continuous(
      limits = range(breaks) - torn$data$pmeans,
      breaks = breaks - torn$data$pmeans,
      labels = breaks
    ) +
    ggtitle(title) +
    theme_minimal() +
    theme(
      plot.title = element_text(hjust = 0.5, size = 11, face = "bold"),
      axis.title = element_text(size = 10),
      axis.text = element_text(size = 9),
      legend.position = "none",
      panel.grid.minor = element_blank(),
      panel.border = element_rect(color = "black", fill = NA, linewidth = 0.5),
      plot.margin = margin(10, 10, 10, 10)
    ) +
    geom_hline(yintercept = 0, linetype = "solid", color = "black", linewidth = 0.5)
}

# Generate tornado plots ---------------------------------------------------

# Define axis breaks for consistent scaling
breaks <- seq(0, 18, 1)

# Create individual plots for each prototype
plots <- list(
  leave = create_tornado_plot(models$leave, "Leave Prototype"),
  remain = create_tornado_plot(models$remain, "Remain Prototype"),
  contested = create_tornado_plot(models$contested, "Contested Prototype", show_xlabel = TRUE)
)

# Combine plots vertically
final_plot <- plot_grid(
  plotlist = plots,
  ncol = 1,
  align = "v",
  rel_heights = c(1, 1, 1.1)  # Extra space for x-axis label on bottom plot
)

# Display plot
print(final_plot)

# Save outputs -------------------------------------------------------------

# Save combined tornado plot
ggsave(
  "output/figures/tornado_plot.pdf",
  plot = final_plot,
  width = 8,
  height = 10,
  units = "in",
  dpi = 300
)

cat("\n=== OUTPUTS SAVED ===\n")
cat("Tornado plot: output/figures/tornado_plot.pdf (Figure 6 in paper)\n")
cat("Regression table: output/tables/table4_regression_results.tex (Table 4 in paper)\n")
