variable "github_owner" {
  description = "GitHub repository owner"
  type        = string
  default     = "faizalrezaa"
}

variable "github_owner_id" {
  description = "GitHub repository owner ID"
  type        = string
  default     = "180072441"
}

variable "github_repository_ids" {
  description = "GitHub repository IDs"
  type        = map(string)

  default = {
    gallery-backend  = "1494562189"
    gallery-frontend = "1494561663"
  }
}

variable "github_branch" {
  description = "Allowed branch for CI authentication"
  type        = string
  default     = "main"
}

variable "repositories" {
  description = "Application repositories"
  type        = set(string)

  default = [
    "gallery-frontend",
    "gallery-backend"
  ]
}