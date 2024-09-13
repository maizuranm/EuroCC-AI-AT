#!/bin/bash
#SBATCH --job-name=training_example
#SBATCH --account=p71550
##SBATCH --account=p70824 # training account, please uncomment for training
#SBATCH --nodes=2
#SBATCH --ntasks-per-node=1  # crucial - only 1 task per dist per node!
#SBATCH --cpus-per-task=256  # incl hyperthreading
#SBATCH --partition=zen3_0512_a100x2
#SBATCH --qos=admin
##SBATCH --qos=zen3_0512_a100x2 # qos for training
#SBATCH --gres=gpu:2
#SBATCH --output=../../output/%x-%j.out
##SBATCH --reservation=

# Change Conda env:
module load miniconda3
eval "$(conda shell.bash hook)"
source /opt/sw/jupyterhub/envs/conda/vsc5/jupyterhub-huggingface-v2/modules

nodes=$(scontrol show hostnames "$SLURM_JOB_NODELIST")
nodes_array=($nodes)
node_0=${nodes_array[0]}

GPUS_PER_NODE=2
NNODES=$SLURM_NNODES
NUM_PROCESSES=$(( $NNODES * $GPUS_PER_NODE ))

# Set the MASTER_ADDR and MASTER_PORT environment variables for PyTorch distributed
export MASTER_ADDR=$node_0
export MASTER_PORT=2955  # You can use any available port

# Set the machine rank for each node dynamically using SLURM_PROCID
export MACHINE_RANK=$SLURM_PROCID

# Specify the path to the Accelerate configuration file
export ACCELERATE_CONFIG_FILE=../config/default_config.yaml

# Run the Python script with Accelerate
accelerate launch --config_file $ACCELERATE_CONFIG_FILE \
  --num_processes $NUM_PROCESSES \
  --num_machines $NNODES \
  --main_process_ip $MASTER_ADDR \
  --main_process_port $MASTER_PORT \
  --machine_rank $MACHINE_RANK \
  ../../examples/1_train.py