variable "github_owner" {
  description = "GitHub repository owner"
  type        = string
  default     = "faizalrezaa"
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