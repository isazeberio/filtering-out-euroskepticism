"""
Full Reader - All Models Variance Analysis

This script processes ALL simulation CSV files to analyze opinion variance across
all 288 model configurations. It combines data from all experiments and calculates
the average variance pattern across the entire simulation space.

Input:  - All CSV files in data/simulation_data/ (288 model variations)
Output: - data/processed/df-total-variance.csv (variance data)
        - output/figures/variance_all_models.pdf (Figure 5 in paper)

This corresponds to Figure 5 in the paper (average opinion variance across all models).
"""

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import os
from pathlib import Path

# Get project root directory
SCRIPT_DIR = Path(__file__).parent
PROJECT_ROOT = SCRIPT_DIR if SCRIPT_DIR.name == 'replication' else SCRIPT_DIR.parent
DATA_DIR = PROJECT_ROOT / "data"
SIMULATION_DIR = DATA_DIR / "simulation_data"
OUTPUT_DIR = PROJECT_ROOT / "output" / "figures"
PROCESSED_DIR = DATA_DIR / "processed"

# Create output directories if they don't exist
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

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

# Parameters to define 
n_agents = 2500
n_timesteps = 72
n_experiments_per_file = 30  # Number of experiments in each file
window = 7 # Window over which to calculate the variance in vote for each agent

# Function to process a single CSV file
def process_csv(file_path):
    df = pd.read_csv(file_path, usecols=['name', 'vote'], nrows=int(n_agents * n_timesteps * n_experiments_per_file))
    votes = df['vote'].values
    reshaped_data = votes.reshape((n_experiments_per_file, n_timesteps, n_agents))
    return np.transpose(reshaped_data, (0, 2, 1))  # (n_experiments_per_file, n_agents, n_timesteps)

# Get all CSV files in the simulation directory (exclude backups and other files)
csv_files = [f for f in SIMULATION_DIR.glob('*.csv')
             if not any(x in f.name.lower() for x in ['backup', 'readme', 'meta'])]
csv_files = [str(f) for f in csv_files]  # Convert Path objects to strings

print(f"Found {len(csv_files)} simulation files in {SIMULATION_DIR}")

# Process all CSV files
all_data = []
total_files = 0
for file in csv_files:
    print(f"Processing file: {file}")
    data = process_csv(file)
    all_data.append(data)
    total_files += 1
    print(f"Files processed: {total_files}")

# Combine all data
final_array = np.concatenate(all_data, axis=0) #.astype(np.float16)
print(f"Total files of experiments processed: {total_files}")
print(f"Shape of final array: {final_array.shape}")

# Calculate the variances of each agent in each timestep in every experiment
variances = rolling_variance(final_array, window_size=window)

# Calculate the average variance at each timestep across experiments and agents
average_variance_per_timestep = np.nanmean(variances, axis=(0, 1))

# Calculate the variance at each timestep across all experiments and agents
variance_per_timestep = np.nanvar(variances, axis=(0, 1))

# Calculate standard deviation for shading in the plot
std_dev_per_timestep = np.sqrt(variance_per_timestep)

# Save variances and standard deviations to CSV files
output_data = pd.DataFrame({
    'variances': average_variance_per_timestep,
    'standard_deviations': std_dev_per_timestep
})
output_file = PROCESSED_DIR / 'df-total-variance.csv'
output_data.to_csv(output_file, index=False)
print(f"Data saved to {output_file}")

# Plot the average variance at each timestep
plt.figure(figsize=(10, 6))

# Plot the data
plt.plot(np.arange(window, n_timesteps, 1), average_variance_per_timestep[window:], label='Average Opinion Variance')

# Fill between ± standard deviation with dark orange color
plt.fill_between(
    np.arange(window, n_timesteps, 1),
    average_variance_per_timestep[window:] - std_dev_per_timestep[window:],
    average_variance_per_timestep[window:] + std_dev_per_timestep[window:],
    color='#FF8C00', alpha=0.2, label='± 1 $\sigma$'
)

# Add title and axis labels
plt.title(f'Average Vote Variance per Day (Total Files: {total_files})', fontsize=16, fontweight='bold')
plt.xlabel('Day', fontsize=12)
plt.ylabel('Average Variance in Vote', fontsize=12)

plt.legend()
plt.grid(True, linestyle='--', alpha=0.7)
plt.tight_layout()

# Save the plot
output_plot = OUTPUT_DIR / 'variance_all_models.pdf'
plt.savefig(output_plot, format='pdf', dpi=300, bbox_inches='tight')
print(f"Plot saved to: {output_plot}")

plt.show()