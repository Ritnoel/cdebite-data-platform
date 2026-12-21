resource "aws_iam_user" "cdebite_local_dev" {
  name = "cdebite-local-dev"
}

resource "aws_iam_user_policy_attachment" "s3_full_access" {
  user       = aws_iam_user.cdebite_local_dev.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_user_policy_attachment" "redshift_full_access" {
  user       = aws_iam_user.cdebite_local_dev.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonRedshiftFullAccess"
}

resource "aws_iam_user_policy" "terraform_iam_read_access" {
  name = "TerraformIAMReadAccess"
  user = aws_iam_user.cdebite_local_dev.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "iam:ListAttachedUserPolicies",
          "iam:GetUser",
          "iam:ListUserPolicies",
          "iam:GetPolicy",
          "iam:GetUserPolicy",
          "iam:GetPolicyVersion",
          "iam:ListPolicies",
          "iam:CreateRole",
          "iam:GetRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:TagRole",
          "iam:PutRolePolicy",
          "iam:AttachRolePolicy",
          "iam:PassRole",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:UntagUser",
          "iam:ListUsers",
          "iam:CreatePolicy",
          "iam:GetPolicy",
          "iam:ListPolicies",
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "secretsmanager:CreateSecret",
          "secretsmanager:RotateSecret",
          "secretsmanager:DescribeSecret",
          "secretsmanager:UpdateSecret",
          "secretsmanager:DeleteSecret",
          "secretsmanager:GetRandomPassword",
          "secretsmanager:TagResource",
          "sqlworkbench:GetAccountInfo",
            "sqlworkbench:GetUserInfo",
            "sqlworkbench:GetAccountSettings",
            "sqlworkbench:GetUserWorkspaceSettings",
            "sqlworkbench:*",
				"redshift:*",
				"secretsmanager:DescribeSecret",
				"secretsmanager:GetSecretValue",
				"secretsmanager:ListSecrets"
        ]

        Resource = "*"
      }
    ]
  })
}