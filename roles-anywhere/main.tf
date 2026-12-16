/**
 * An IAM Roles Anywhere trust anchor for one CA, and the profiles that hand out sessions to the
 * certificates it vouches for. The roles themselves come from ../role, with a principal of
 * rolesanywhere.amazonaws.com and conditions on this anchor's ARN (aws:SourceArn) and the
 * certificate's subject (aws:PrincipalTag/x509Subject/CN).
 *
 * The anchor and profiles live in the region of the aws provider the caller passes. The AWS provider
 * v6 gives Roles Anywhere's resources no `region` argument, so that has to be a provider alias.
 */

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6"
    }
  }
}

resource "aws_rolesanywhere_trust_anchor" "this" {
  name    = var.name
  enabled = true

  source {
    source_type = "CERTIFICATE_BUNDLE"
    source_data {
      x509_certificate_data = var.ca_certificate
    }
  }
}

resource "aws_rolesanywhere_profile" "this" {
  for_each = var.profiles

  name             = each.key
  enabled          = true
  duration_seconds = each.value.duration_seconds
  role_arns        = each.value.role_arns
}

output "trust_anchor_arn" {
  value = aws_rolesanywhere_trust_anchor.this.arn
}

output "profile_arns" {
  value = { for name, profile in aws_rolesanywhere_profile.this : name => profile.arn }
}
