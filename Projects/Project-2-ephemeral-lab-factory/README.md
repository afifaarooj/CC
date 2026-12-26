# Project 2 - Tag-Driven Ephemeral Lab Environment Factory

## Directory Structure
- terraform/modules/network: VPC, subnet, routing and security group
- terraform/modules/lab_instance: tagged EC2 instances for one lab
- terraform/environments: root configuration that calls the modules
- ansible/inventory: dynamic EC2 inventory
- ansible/roles: common, web, php and devops roles
- scripts: provision, verify, destroy and expire labs
- screenshots: evidence for each task
- docs: notes and architecture diagrams
- report: final PDF report

## State Isolation
- Lab ID is owner-environment, for example afifa-dev.
- Each lab has its own Terraform workspace (same name as the lab ID) and its own tfvars file in terraform/environments/lab/labs/.
- Every command selects the state explicitly: TF_WORKSPACE=<lab-id> terraform <command> -var-file=labs/<lab-id>.tfvars
- A precondition on the EC2 instances rejects a plan when the workspace and lab ID do not match.
