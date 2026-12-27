# Assignment 02: Multi-Tier Web Stack (Terraform + Nginx)

## Architecture
```mermaid
flowchart TD
  C[Client] -->|HTTPS 443| IGW[Internet Gateway]
  IGW --> N[Nginx proxy]
  N -->|HTTP 80| W1[web-1 primary]
  N -->|HTTP 80| W2[web-2 primary]
  N -->|HTTP 80| W3[web-3 backup]
```

## Prerequisites
AWS CLI, Terraform 1.9 or newer, an SSH key pair, and an AWS account in region ap-southeast-1.

## Deployment
    cp terraform.tfvars.example terraform.tfvars
    terraform init
    terraform validate
    terraform plan -out=assignment02.tfplan
    terraform apply assignment02.tfplan

Cleanup: `terraform destroy`

## Networking
The VPC is created in the root main.tf. Its ID and default route table ID are passed to the networking module, which creates the public subnet and Internet Gateway. The default route table sends 0.0.0.0/0 traffic to the Internet Gateway.

## Modules
| Module | Inputs | Outputs |
|---|---|---|
| networking | vpc_id, default_route_table_id, subnet_cidr_block, availability_zone, env_prefix, common_tags | vpc_id, subnet_id, igw_id, route_table_id |
| security | vpc_id, env_prefix, my_ip, common_tags | nginx_sg_id, backend_sg_id |
| webserver | env_prefix, instance_name, instance_type, ami_id, availability_zone, subnet_id, security_group_id, public_key, script_path, instance_suffix, common_tags | instance_id, public_ip, private_ip |

## Security groups
- Nginx: SSH (22) from the Codespace IP; HTTP (80) and HTTPS (443) from anywhere.
- Backends: SSH (22) from the Codespace IP; HTTP (80) only from the Nginx security group.

## Backend configuration
The upstream block in /etc/nginx/nginx.conf uses the private IPs of the backends on port 80. web-3 is marked as backup. Custom error pages (404, 502, 503) and rate limiting (5 requests per second, burst 5, status 429) were configured on the Nginx instance.

## Tests
- Load balancing: web-1 and web-2 both answered.
- Cache: first request MISS, second request HIT.
- Failover: web-3 answered when both primaries were stopped.
- Rate limit: 30 parallel requests returned 6 x 200 and 24 x 429.
- Health check: scripts/health-check.sh logged ALERT and RECOVERED for web-1. It only alerts; it does not restart Apache.

## Log locations
- /var/log/nginx/access.log
- /var/log/nginx/error.log
- /var/log/cloud-init-output.log
- ~/backend-health.log (Nginx instance)

## Troubleshooting
- SSH timeout: the Codespace IP changed, so run terraform apply again.
- 502 error: check that httpd is active, the private IPs are correct, and the backend security group allows port 80 from Nginx.

## Limitations
The backup test shows that web-3 serves traffic when both primaries are down. The single Nginx proxy and the single Availability Zone are still single points of failure.