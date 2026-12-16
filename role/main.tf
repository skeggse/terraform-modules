terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      # For aws_iam_role_policy_attachments_exclusive.
      version = ">= 5.72"
    }
  }

  # To support optional variables.
  required_version = ">= 1.3.0"
}

data "aws_iam_policy_document" "assume_policy" {
  dynamic "statement" {
    for_each = var.assume_role_principals

    content {
      effect = "Allow"
      principals {
        type        = statement.value.type
        identifiers = statement.value.identifiers
      }
      # Roles Anywhere also tags the session with the certificate's subject and sets its source
      # identity, which take their own actions.
      actions = (
        contains(tolist(statement.value.identifiers), "rolesanywhere.amazonaws.com")
        ? ["sts:AssumeRole", "sts:TagSession", "sts:SetSourceIdentity"]
        : [
          can(regex("^arn:aws:iam::[^:]*:oidc-provider/", tolist(statement.value.identifiers)[0]))
          ? "sts:AssumeRoleWithWebIdentity"
          : "sts:AssumeRole"
        ]
      )

      dynamic "condition" {
        for_each = coalesce(statement.value.conditions, [])

        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

resource "aws_iam_policy" "policy" {
  name        = var.name
  description = "Policy for ${var.description}"
  policy      = var.policy

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_iam_role" "role" {
  name               = var.name
  description        = "Role for ${var.description}"
  assume_role_policy = data.aws_iam_policy_document.assume_policy.json
}

resource "aws_iam_role_policy_attachment" "attach" {
  role       = aws_iam_role.role.name
  policy_arn = aws_iam_policy.policy.arn

  lifecycle {
    create_before_destroy = true
  }
}

# Attaches var.policy_arns, and detaches any managed policy attached outside this module.
resource "aws_iam_role_policy_attachments_exclusive" "managed" {
  role_name   = aws_iam_role.role.name
  policy_arns = concat([aws_iam_policy.policy.arn], tolist(var.policy_arns))
}

output "arn" {
  value = aws_iam_role.role.arn
}
