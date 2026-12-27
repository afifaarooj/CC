# Project 2: Tag-Driven Ephemeral Lab Environment Factory

## 1. Overview and architecture
One command creates a temporary AWS lab, configures it with Ansible, and tags it with an expiry time. A cron job on the controller destroys the lab after that time.

```mermaid
flowchart LR
  C["Controller: Ubuntu VM<br/>Bash, Terraform, Ansible, cron"] -->|terraform apply / destroy| A
  C -->|SSH 22| E
  U["Browser"] -->|web 80, php 8080, devops 3000| E
  subgraph A["AWS ap-south-1: one set per lab"]
    subgraph V["VPC 10.20.0.0/16"]
      subgraph S["Public subnet 10.20.1.0/24"]
        E["EC2 (1 to 3)<br/>tags: Owner, Environment, Profile, ExpiresAt"]
      end
    end
    G["Internet Gateway + route table + security group"]
  end
```

**Directories:** `terraform/` modules and lab root; `ansible/` inventory, playbook and roles; `scripts/` lifecycle automation; `screenshots/` evidence; `docs/` extra notes; `report/` PDF report.

## 2. Prerequisites and deployment sequence
- Ubuntu controller with Terraform, AWS CLI v2, Ansible, python3-boto3, amazon.aws collection, curl and cron
- AWS credentials configured with `aws configure` (never committed)
- SSH key pair `~/.ssh/project2_lab` kept outside the repository

```bash
scripts/provision-lab.sh <owner> <dev|test|demo> <web|php|devops> <ExpiresAt-UTC> [count]
scripts/verify-lab.sh <lab-id>
scripts/destroy-lab.sh <lab-id>
```
Example: `scripts/provision-lab.sh afifa dev web 2027-01-10T12:00:00Z`

## 3. Terraform variables, modules, outputs and state
- Variables: region, owner, environment, profile, expires_at, admin_cidrs, client_cidrs, instance_count (see `terraform.tfvars.example`)
- Module `network`: VPC, subnet, internet gateway, route table, security group
- Module `lab_instance`: key pair and EC2 instances with the required tags
- Output `instances`: ID, public IP, profile and URL of each instance
- State: one workspace per lab (`<owner>-<environment>`). A precondition rejects a workspace that does not match the variables. State stays on the controller and is not committed.

## 4. Ansible and Bash automation
- Dynamic inventory `ansible/inventory/aws_ec2.yml` filters by Owner and Environment, groups by Profile and Environment, and fails if a required tag is missing
- Roles: `common` (landing page), `web` (Nginx), `php` (Nginx and PHP-FPM), `devops` (Docker Compose Nginx)
- Scripts: `provision-lab.sh`, `verify-lab.sh`, `destroy-lab.sh`, `expire-labs.sh`, shared `common.sh`

## 5. Security decisions and known limitations
- SSH and application ports are limited to the controller's public IP
- IMDSv2 is required
- Keys, state, real tfvars and lab records are excluded by `.gitignore`
- Limitations: pages use HTTP only; the IAM user has AmazonEC2FullAccess, which is broader than least privilege; state is local; expiry runs only while the controller is on; a changed public IP needs a new apply; default AWS quota allows 5 VPCs per region

## 6. Troubleshooting and recovery
- SSH or page timeout: check the current public IP and run `provision-lab.sh` again with the same arguments
- Failed provision: fix the cause and run it again, or remove the lab with `destroy-lab.sh <lab-id>`
- Inventory fails: a required tag is missing on an instance
- Failed destroy: read `lab-records/<lab-id>-destroy.log`, then run `destroy-lab.sh` again

## 7. Scheduled expiry and cleanup
The controller is an Ubuntu VM, independent of the lab servers. Crontab entry:

```
* * * * * <project>/scripts/expire-labs.sh >> <project>/lab-records/cron.log 2>&1
```
The scheduled path does not prompt, but checks the record, workspace, expiry and live tags first. Events are logged in `lab-records/lifecycle.log`. After the project, destroy remaining labs with `destroy-lab.sh` and remove the job with `crontab -e`.

## AI assistance
An AI assistant (Claude) was used for guidance and script drafting. The commands were run and tested by the author.

## 8. Verification results and screenshots

### project2_part1_gitignore
![project2_part1_gitignore](screenshots/project2_part1_gitignore.png)

### project2_part1_project_structure
![project2_part1_project_structure](screenshots/project2_part1_project_structure.png)

### project2_part1_pull_request
![project2_part1_pull_request](screenshots/project2_part1_pull_request.png)

### project2_part2_section1_code_2
![project2_part2_section1_code_2](screenshots/project2_part2_section1_code_2.png)

### project2_part2_section1_code
![project2_part2_section1_code](screenshots/project2_part2_section1_code.png)

### project2_part2_section1_plan
![project2_part2_section1_plan](screenshots/project2_part2_section1_plan.png)

### project2_part2_section1_result
![project2_part2_section1_result](screenshots/project2_part2_section1_result.png)

### project2_part2_section2_code_2
![project2_part2_section2_code_2](screenshots/project2_part2_section2_code_2.png)

### project2_part2_section2_code_3
![project2_part2_section2_code_3](screenshots/project2_part2_section2_code_3.png)

### project2_part2_section2_code
![project2_part2_section2_code](screenshots/project2_part2_section2_code.png)

### project2_part2_section2_result
![project2_part2_section2_result](screenshots/project2_part2_section2_result.png)

### project2_part2_section2_validation_1
![project2_part2_section2_validation_1](screenshots/project2_part2_section2_validation_1.png)

### project2_part2_section2_validation_2
![project2_part2_section2_validation_2](screenshots/project2_part2_section2_validation_2.png)

### project2_part2_section3_code
![project2_part2_section3_code](screenshots/project2_part2_section3_code.png)

### project2_part2_section3_plan
![project2_part2_section3_plan](screenshots/project2_part2_section3_plan.png)

### project2_part2_section3_result_2
![project2_part2_section3_result_2](screenshots/project2_part2_section3_result_2.png)

### project2_part2_section3_result
![project2_part2_section3_result](screenshots/project2_part2_section3_result.png)

### project2_part3_section1_code
![project2_part3_section1_code](screenshots/project2_part3_section1_code.png)

### project2_part3_section1_run_2
![project2_part3_section1_run_2](screenshots/project2_part3_section1_run_2.png)

### project2_part3_section1_run
![project2_part3_section1_run](screenshots/project2_part3_section1_run.png)

### project2_part3_section2_code_2
![project2_part3_section2_code_2](screenshots/project2_part3_section2_code_2.png)

### project2_part3_section2_code
![project2_part3_section2_code](screenshots/project2_part3_section2_code.png)

### project2_part3_section2_run_devops_page
![project2_part3_section2_run_devops_page](screenshots/project2_part3_section2_run_devops_page.png)

### project2_part3_section2_run_devops
![project2_part3_section2_run_devops](screenshots/project2_part3_section2_run_devops.png)

### project2_part3_section2_run_php_page
![project2_part3_section2_run_php_page](screenshots/project2_part3_section2_run_php_page.png)

### project2_part3_section2_run_php
![project2_part3_section2_run_php](screenshots/project2_part3_section2_run_php.png)

### project2_part3_section2_run
![project2_part3_section2_run](screenshots/project2_part3_section2_run.png)

### project2_part3_section2_run_web
![project2_part3_section2_run_web](screenshots/project2_part3_section2_run_web.png)

### project2_part3_section3_code_2
![project2_part3_section3_code_2](screenshots/project2_part3_section3_code_2.png)

### project2_part3_section3_code
![project2_part3_section3_code](screenshots/project2_part3_section3_code.png)

### project2_part3_section3_run
![project2_part3_section3_run](screenshots/project2_part3_section3_run.png)

### project2_part4_section1_after
![project2_part4_section1_after](screenshots/project2_part4_section1_after.png)

### project2_part4_section1_before_2
![project2_part4_section1_before_2](screenshots/project2_part4_section1_before_2.png)

### project2_part4_section1_before
![project2_part4_section1_before](screenshots/project2_part4_section1_before.png)

### project2_part4_section2_after
![project2_part4_section2_after](screenshots/project2_part4_section2_after.png)

### project2_part4_section2_before
![project2_part4_section2_before](screenshots/project2_part4_section2_before.png)

### project2_part5_aws_cleanup
![project2_part5_aws_cleanup](screenshots/project2_part5_aws_cleanup.png)

### project2_part5_final_demo
![project2_part5_final_demo](screenshots/project2_part5_final_demo.png)

### project2_part5_readme_report
![project2_part5_readme_report](screenshots/project2_part5_readme_report.png)

### project2_part5_terraform_destroy
![project2_part5_terraform_destroy](screenshots/project2_part5_terraform_destroy.png)
