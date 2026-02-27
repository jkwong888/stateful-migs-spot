locals {
  name_prefix = var.name_prefix
}

# ------------------------------------------------------------------------------
# 0. Data Sources for Verification
# ------------------------------------------------------------------------------
data "google_project" "app_project" {
  project_id = var.project_id
}

data "google_project" "vpc_host_project" {
  project_id = var.vpc_project
}

data "google_compute_network" "app_network" {
  project = data.google_project.vpc_host_project.project_id
  name    = var.vpc_id
}

data "google_compute_subnetwork" "app_subnet" {
  project = data.google_project.vpc_host_project.project_id
  region  = var.region
  name    = var.subnet_id
}

# ------------------------------------------------------------------------------
# 1. Instance Template
# ------------------------------------------------------------------------------
resource "google_compute_instance_template" "app_template" {
  project      = data.google_project.app_project.project_id
  name_prefix  = "${local.name_prefix}-template-"
  machine_type = var.machine_type

  # Spot VM configuration
  scheduling {
    preemptible                 = true
    automatic_restart           = false
    provisioning_model          = "SPOT"
    instance_termination_action = "STOP" # Can be STOP or DELETE, typically STOP for stateful
  }

  disk {
    source_image = var.boot_disk_image
    auto_delete  = true
    boot         = true
    device_name  = "boot-disk"
    disk_size_gb = var.boot_disk_size
    disk_type    = var.boot_disk_type
  }

  network_interface {
    network    = data.google_compute_network.app_network.self_link
    subnetwork = data.google_compute_subnetwork.app_subnet.self_link
  }

  metadata = {
    startup-script = templatefile("${path.module}/startup-script.sh", {
      APP_PORT = var.app_port
    })
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ------------------------------------------------------------------------------
# 2. Health Check
# ------------------------------------------------------------------------------
resource "google_compute_region_health_check" "app_health_check" {
  project             = data.google_project.app_project.project_id
  region              = var.region
  name                = "${local.name_prefix}-hc"
  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  http_health_check {
    port         = var.app_port
    request_path = "/healthz"
  }
}

# ------------------------------------------------------------------------------
# 3. Stateful Managed Instance Group (MIG)
# ------------------------------------------------------------------------------
resource "google_compute_instance_group_manager" "app_mig" {
  project            = data.google_project.app_project.project_id
  zone               = var.zone
  name               = "${local.name_prefix}-mig"
  base_instance_name = "${local.name_prefix}-vm"

  named_port {
    name = "http"
    port = var.app_port
  }

  version {
    instance_template = google_compute_instance_template.app_template.self_link
    name              = "v1"
  }

  # Stateful configuration: Preserve the boot disk
  stateful_disk {
    device_name = "boot-disk"
    delete_rule = "NEVER"
  }

  target_size = 1 # Or more, depending on requirements

  auto_healing_policies {
    health_check      = google_compute_region_health_check.app_health_check.self_link
    initial_delay_sec = 180 # Give the startup script time to install Node.js
  }

  # Required for stateful MIGs
  update_policy {
    type                  = "OPPORTUNISTIC"
    minimal_action        = "REPLACE"
    max_surge_fixed       = 0
    max_unavailable_fixed = 3
  }
}

# ------------------------------------------------------------------------------
# 4. Regional Load Balancer
# ------------------------------------------------------------------------------

# Backend Service
resource "google_compute_region_backend_service" "app_backend" {
  count                 = var.create_load_balancer ? 1 : 0
  project               = data.google_project.app_project.project_id
  region                = var.region
  name                  = "${local.name_prefix}-bes"
  protocol              = "HTTP"
  port_name             = "http"
  load_balancing_scheme = "EXTERNAL_MANAGED"

  health_checks = [google_compute_region_health_check.app_health_check.self_link]

  backend {
    group           = google_compute_instance_group_manager.app_mig.instance_group
    capacity_scaler = 1.0
  }
}

# URL Map
resource "google_compute_region_url_map" "app_url_map" {
  count           = var.create_load_balancer ? 1 : 0
  project         = data.google_project.app_project.project_id
  region          = var.region
  name            = "${local.name_prefix}-url-map"
  default_service = google_compute_region_backend_service.app_backend[0].self_link
}

# Target HTTP Proxy
resource "google_compute_region_target_http_proxy" "app_proxy" {
  count   = var.create_load_balancer ? 1 : 0
  project = data.google_project.app_project.project_id
  region  = var.region
  name    = "${local.name_prefix}-proxy"
  url_map = google_compute_region_url_map.app_url_map[0].self_link
}

# IP Address
resource "google_compute_address" "app_lb_address" {
  count        = var.create_load_balancer ? 1 : 0
  project      = data.google_project.app_project.project_id
  region       = var.region
  name         = "${local.name_prefix}-ip"
  network_tier = "STANDARD" # or PREMIUM
}

# Forwarding Rule
resource "google_compute_forwarding_rule" "app_forwarding_rule" {
  count                 = var.create_load_balancer ? 1 : 0
  project               = data.google_project.app_project.project_id
  region                = var.region
  name                  = "${local.name_prefix}-fr"
  ip_protocol           = "TCP"
  port_range            = "80"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  target                = google_compute_region_target_http_proxy.app_proxy[0].self_link
  ip_address            = google_compute_address.app_lb_address[0].self_link
}

# ------------------------------------------------------------------------------
# 5. Firewall Rule for Health Checks
# ------------------------------------------------------------------------------
resource "google_compute_firewall" "allow_health_check" {
  project = data.google_project.vpc_host_project.project_id
  name    = "${local.name_prefix}-allow-hc"
  network = data.google_compute_network.app_network.self_link

  # Source IP ranges for Google Cloud Health Check probes and IAP
  # 130.211.0.0/22, 35.191.0.0/16
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]

  allow {
    protocol = "tcp"
    ports    = [tostring(var.app_port)]
  }
}
