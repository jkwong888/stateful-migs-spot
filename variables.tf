variable "project_id" {
  description = "The project ID to deploy to"
  type        = string
}

variable "region" {
  description = "The region to deploy to"
  type        = string
}

variable "zone" {
  description = "The zone to deploy to"
  type        = string
}

variable "vpc_project" {
  description = "The project ID of the Shared VPC (if using one). Otherwise, same as project_id"
  type        = string
}

variable "vpc_id" {
  description = "The VPC network to attach the instance to (self_link or name)"
  type        = string
}

variable "subnet_id" {
  description = "The subnetwork to attach the instance to (self_link or name)"
  type        = string
}

variable "machine_type" {
  description = "The machine type for the instances"
  type        = string
  default     = "e2-medium"
}

variable "boot_disk_size" {
  description = "The size of the boot disk in GB"
  type        = number
  default     = 20
}

variable "boot_disk_type" {
  description = "The type of the boot disk (e.g. pd-standard, pd-ssd)"
  type        = string
  default     = "pd-balanced"
}

variable "boot_disk_image" {
  description = "The image to use for the boot disk"
  type        = string
  default     = "debian-cloud/debian-12"
}

variable "app_port" {
  description = "The port the Node.js app listens on"
  type        = number
  default     = 8080
}

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
  default     = "stateful-mig"
}

variable "create_load_balancer" {
  description = "Whether to create a regional external application load balancer"
  type        = bool
  default     = true
}
