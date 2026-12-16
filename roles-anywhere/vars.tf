variable "name" {
  description = "The trust anchor's name"
  type        = string
}

variable "ca_certificate" {
  description = "The PEM certificate of the CA the trust anchor trusts"
  type        = string
}

variable "profiles" {
  description = "Profiles by name, each with the roles it may hand out sessions as and its longest session"
  type = map(object({
    role_arns        = list(string)
    duration_seconds = optional(number, 3600)
  }))
}
