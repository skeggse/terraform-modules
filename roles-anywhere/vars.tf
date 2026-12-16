variable "name" {
  type        = string
  description = "The role's name."
}

variable "description" {
  type        = string
  description = "The role's description."
}

variable "profile_name" {
  type        = string
  description = "The profile's name, which is also the trust anchor's when this module makes one."
}

variable "cn" {
  type        = string
  description = "The CN of the certificate that may assume the role."
}

variable "ca_certificate" {
  type        = string
  default     = null
  description = "A PEM CA certificate to make a trust anchor of. Give this or trust_anchor_arn."
}

variable "trust_anchor_arn" {
  type        = string
  default     = null
  description = "An existing trust anchor to trust instead of making one. Give this or ca_certificate."

  validation {
    condition     = (var.trust_anchor_arn == null) != (var.ca_certificate == null)
    error_message = "Give exactly one of ca_certificate and trust_anchor_arn."
  }
}

variable "inline_policies" {
  type        = map(string)
  default     = {}
  description = "The role's inline policies, by name: each a JSON policy document."
}

variable "policy_arns" {
  type        = set(string)
  default     = []
  description = "The managed policies to attach to the role."
}

variable "duration_seconds" {
  type        = number
  default     = 3600
  description = "The longest session the profile hands out."
}
