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
