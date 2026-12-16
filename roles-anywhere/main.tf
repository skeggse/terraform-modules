/**
 * A role that one X.509 certificate assumes through IAM Roles Anywhere, and the profile that hands out
 * sessions as it. The role trusts a trust anchor and the certificate's CN: the anchor this module makes
 * from `ca_certificate`, or an existing one at `trust_anchor_arn`, where several roles share one CA.
 *
 * The role has exactly the policies given here: an apply deletes any inline policy or attachment it
 * finds besides them, such as ones made by hand before the role was imported.
 */

terraform {
  # For trust_anchor_arn's validation, which refers to another variable.
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6"
      # Roles Anywhere's resources take no `region` argument (provider v6 treats the service as
      # global), so the trust anchor and the profile come from this alias, set to their region.
      configuration_aliases = [aws.roles_anywhere]
    }
  }
}

resource "aws_rolesanywhere_trust_anchor" "this" {
  count = var.ca_certificate == null ? 0 : 1

  name    = var.profile_name
  enabled = true

  source {
    source_type = "CERTIFICATE_BUNDLE"
    source_data {
      x509_certificate_data = var.ca_certificate
    }
  }

  provider = aws.roles_anywhere
}

locals {
  trust_anchor_arn = var.ca_certificate == null ? var.trust_anchor_arn : aws_rolesanywhere_trust_anchor.this[0].arn
}

# Roles Anywhere tags the session with the certificate's subject and sets its source identity, so it
# needs sts:TagSession and sts:SetSourceIdentity besides sts:AssumeRole.
data "aws_iam_policy_document" "assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession", "sts:SetSourceIdentity"]
    principals {
      type        = "Service"
      identifiers = ["rolesanywhere.amazonaws.com"]
    }
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [local.trust_anchor_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:PrincipalTag/x509Subject/CN"
      values   = [var.cn]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = var.name
  description        = var.description
  assume_role_policy = data.aws_iam_policy_document.assume.json
}

resource "aws_iam_role_policy" "this" {
  for_each = var.inline_policies

  name   = each.key
  role   = aws_iam_role.this.id
  policy = each.value
}

resource "aws_iam_role_policies_exclusive" "this" {
  role_name    = aws_iam_role.this.name
  policy_names = keys(var.inline_policies)

  depends_on = [aws_iam_role_policy.this]
}

resource "aws_iam_role_policy_attachment" "this" {
  for_each = var.policy_arns

  role       = aws_iam_role.this.name
  policy_arn = each.value
}

resource "aws_iam_role_policy_attachments_exclusive" "this" {
  role_name   = aws_iam_role.this.name
  policy_arns = var.policy_arns

  depends_on = [aws_iam_role_policy_attachment.this]
}

resource "aws_rolesanywhere_profile" "this" {
  name             = var.profile_name
  enabled          = true
  duration_seconds = var.duration_seconds
  role_arns        = [aws_iam_role.this.arn]
  provider         = aws.roles_anywhere
}

output "trust_anchor_arn" {
  value = local.trust_anchor_arn
}

output "profile_arn" {
  value = aws_rolesanywhere_profile.this.arn
}

output "role_arn" {
  value = aws_iam_role.this.arn
}

output "role_name" {
  value = aws_iam_role.this.name
}
