# Stateful Managed Instance Group with Spot VMs

This Terraform module deploys a Google Cloud Regional Managed Instance Group (MIG) populated with Spot VMs. The MIG is configured to be stateful, preserving the boot disk on instance recreation. It automatically heals unhealthy instances based on an HTTP health check.

A regional HTTP load balancer is also provisioned to route incoming traffic on port 80 to the MIG instances on the configured application port. The module deploys a lightweight Node.js healthcheck application onto each instance using a startup script.

## Features
- **Spot VMs**: Cost-effective compute for fault-tolerant workloads.
- **Stateful MIG**: Automatically preserves the boot disk during preemptions and auto-healing events.
- **Auto-Healing**: Replaces instances that fail HTTP health checks on the `/healthz` endpoint.
- **Regional Load Balancing**: Distributed traffic routing across the region to healthy instances.
- **Automated Startup**: Deploys a Node.js server out of the box to quickly verify the health checks.

## Prerequisites
- A Google Cloud Project.
- A target VPC network and subnetwork.
- **Proxy-Only Subnet**: To use the regional external application load balancer provisioned by this module, your VPC network **must** have a [proxy-only subnet](https://cloud.google.com/load-balancing/docs/proxy-only-subnets) configured for the region. Without this, the load balancer creation will fail.

## Inputs
- `project_id`: The GCP project ID for resources.
- `vpc_project`: The GCP project ID hosting the Shared VPC.
- `vpc_id`: The VPC network name or self-link.
- `subnet_id`: The subnetwork name or self-link.
- `region`: The GCP region for deployment.
- `machine_type` (Optional, default `e2-medium`): The compute machine type.
- `boot_disk_size` (Optional, default `20`): The size of the boot disk in GB.
- `boot_disk_type` (Optional, default `pd-balanced`): The disk type for the boot disk.
- `boot_disk_image` (Optional, default `debian-cloud/debian-12`): The base OS image.
- `app_port` (Optional, default `8080`): The internal port for the Node.js application and health check.
- `name_prefix` (Optional, default `stateful-mig`): A naming prefix for all created resources.
- `create_load_balancer` (Optional, default `true`): Whether to provision the regional external application load balancer components.

## Outputs
- `instance_template_self_link`: Self-link of the instance template.
- `mig_self_link`: Self-link of the Managed Instance Group.
- `load_balancer_ip`: The external IP address of the regional load balancer.
- `health_check_self_link`: Self-link of the regional health check.
