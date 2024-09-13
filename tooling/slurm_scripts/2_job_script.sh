#!/bin/bash

#SBATCH --job-name=training_example
#SBATCH --account=p71550
##SBATCH --account=p70824 # training account, please uncomment for training
#SBATCH --nodes=2                    # Number of nodes
#SBATCH --ntasks-per-node=1          # Number of tasks per node
#SBATCH --cpus-per-task=256          # Number of CPU cores per task (including hyperthreading if needed)
#SBATCH --partition=zen3_0512_a100x2
#SBATCH --qos=admin
##SBATCH --qos=zen3_0512_a100x2 # qos for training
#SBATCH --gres=gpu:2                 # Number of GPUs per node
#SBATCH --output=../../output/%x-%j.out  # Output file
##SBATCH --reservation=

######################
### Set Environment ###
######################
module load miniconda3
eval "$(conda shell.bash hook)"
source /opt/sw/jupyterhub/envs/conda/vsc5/jupyterhub-huggingface-v2/modules  # Activate the conda environment
export GPUS_PER_NODE=2  # Set the number of GPUs per node

######################
#### Set Network #####
######################
# Get the IP address of the master node (head node)
# head_node_ip=$(scontrol show hostnames $SLURM_JOB_NODELIST | head -n 1)
head_node_ip=${nodes_array[0]}

######################
#### Prepare Launch ###
######################
# Configure Accelerate launch command
MACHINE_RANK=$SLURM_PROCID
export LAUNCHER="accelerate launch \
    --machine_rank $MACHINE_RANK \
    --num_processes $((SLURM_NNODES * GPUS_PER_NODE)) \
    --num_machines $SLURM_NNODES \
    --main_process_ip $head_node_ip \
    --main_process_port 29500"  # Any available port can be used

# Set the path to the Accelerate configuration directory
export ACCELERATE_DIR="${ACCELERATE_DIR:-../config}"
export SCRIPT="../../examples/1_train.py"  # Path to your Python training script
export SCRIPT_ARGS=" \
    --mixed_precision bf16 \
    --dynamo_backend 'eager' \
    --output_dir ../../examples/output \
    "

# Combine all commands
export CMD="$LAUNCHER $SCRIPT $SCRIPT_ARGS"

# Execute the command with srun to run on multiple nodes
srun $CMD