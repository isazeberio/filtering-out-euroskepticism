"""
Data Reader - Single Model Variance Analysis

This script analyzes opinion variance over time for a single GAMA simulation model.
It calculates rolling variance to show how much agents' opinions fluctuate during
the Brexit campaign simulation.

Input:  - Single simulation CSV file from data/simulation_data/
Output: - Figure showing average opinion variance per day
        - Saved as output/figures/opinion_variance_plot.pdf

This corresponds to Figure 4 in the paper (example variance convergence plot).
"""

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from pathlib import Path

# Get project root directory (works from any location)
SCRIPT_DIR = Path(__file__).parent
PROJECT_ROOT = SCRIPT_DIR if SCRIPT_DIR.name == 'replication' else SCRIPT_DIR.parent
DATA_DIR = PROJECT_ROOT / "data"
SIMULATION_DIR = DATA_DIR / "simulation_data"
OUTPUT_DIR = PROJECT_ROOT / "output" / "figures"

# Create output directory if it doesn't exist
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

# Parameters to define
n_agents = 2500
n_timesteps = 72
n_experiments = 30
data_file_name = SIMULATION_DIR / 'r_i_sw_oc_h0.7_s0.5.csv'
window = 7 # Window over which to calculate the variance in vote for each agent

# Read the CSV file with the raw data
df = pd.read_csv(data_file_name, usecols=['name', 'vote'], nrows=int(n_agents * n_timesteps * n_experiments))
print("Full DataFrame shape:", df.shape)

# Create array of data with shape (n_experiments, n_agents, n_timesteps)
votes = df['vote'].values
reshaped_data = votes.reshape((n_experiments, n_timesteps, n_agents))
final_array = np.transpose(reshaped_data, (0, 2, 1)) # (n_experiments, n_agents, n_timesteps)

# Checking the correctness of the array (this can be commented out)
# votes = np.asarray(votes)
# print(votes[25:int(n_timesteps * n_agents):n_agents])
# print(final_array[0, 25, :])

# Function to calculate the variance in opinion of the agents
def rolling_variance(data, window_size):
    """
    Calculate rolling variance for each agent in each experiment.
    
    Parameters:
    data (numpy.array): Array of shape (n_experiments, n_agents, n_timesteps)
    window_size (int): Size of the rolling window
    
    Returns:
    numpy.array: Array of rolling variances with shape (n_experiments, n_agents, n_timesteps)
    """
    n_experiments, n_agents, n_timesteps = data.shape
    
    # Ensure the window size is not larger than the number of timesteps
    window_size = min(window_size, n_timesteps)
    
    # Create a rolling window view of the data
    rolling_view = np.lib.stride_tricks.sliding_window_view(data, window_shape=window_size, axis=2)
    
    # Calculate variance along the time axis (axis=3) for each window
    variances = np.var(rolling_view, axis=3)
    
    # Pad the result to match the original timesteps dimension
    padding = np.full((n_experiments, n_agents, window_size - 1), np.nan)
    return np.concatenate([padding, variances], axis=2)

# Calculate the variances of each agent in each timestep in every experiment
variances = rolling_variance(final_array, window_size = window)

# Calculate the average variance at each timestep across experiments and agents
average_variance_per_timestep = np.nanmean(variances, axis=(0, 1))

# Calculate the variance at each timestep across all experiments and agents
variance_per_timestep = np.nanvar(variances, axis=(0, 1))

# Calculate standard deviation for shading in the plot
std_dev_per_timestep = np.sqrt(variance_per_timestep)

# Plot the average variance at each timestep
plt.figure(figsize=(10, 6))  # Optional: Set the figure size

# Plot the data
plt.plot(np.arange(window, n_timesteps, 1),average_variance_per_timestep[window:], label= 'Average Vote Variance')

# Fill between ± standard deviation with dark orange color
plt.fill_between(
    np.arange(window, n_timesteps, 1),
    average_variance_per_timestep[window:] - std_dev_per_timestep[window:],
    average_variance_per_timestep[window:] + std_dev_per_timestep[window:],
    color='#FF8C00', alpha=0.2, label='± 1 $\sigma$'  # Dark orange hex code
)

# Add title and axis labels
plt.title('Average Opinion Variance per Day', fontsize=16, fontweight='bold')
plt.xlabel('Day', fontsize=12)
plt.ylabel('Average Variance in Opinion', fontsize=12)

plt.legend()

# Optional: Add a grid for better readability
plt.grid(True, linestyle='--', alpha=0.7)

# Show the plot
plt.tight_layout()  # Adjusts the plot to ensure everything fits without overlapping
plt.show()

plt.savefig(OUTPUT_DIR / "opinion_variance_plot.pdf", format='pdf')
print(f"Plot saved to: {OUTPUT_DIR / 'opinion_variance_plot.pdf'}")
