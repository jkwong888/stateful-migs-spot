terraform {
  required_version = ">= 1.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
  }
  backend "gcs" {
    bucket = "jkwng-altostrat-com-tf-state"
    prefix = "terraform/state/stateful-mig-spot"
  }
}
