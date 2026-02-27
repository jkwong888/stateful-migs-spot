output "instance_template_self_link" {
  description = "Self-link of the created instance template"
  value       = google_compute_instance_template.app_template.self_link
}

output "mig_self_link" {
  description = "Self-link of the created Managed Instance Group"
  value       = google_compute_instance_group_manager.app_mig.self_link
}

output "load_balancer_ip" {
  description = "The external IP address of the regional load balancer (if created)"
  value       = length(google_compute_address.app_lb_address) > 0 ? google_compute_address.app_lb_address[0].address : null
}

output "health_check_self_link" {
  description = "Self-link of the regional health check"
  value       = google_compute_region_health_check.app_health_check.self_link
}
