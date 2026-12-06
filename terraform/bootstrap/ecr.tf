resource "aws_ecr_repository" "fp_ecr_repo" {
  name = "devops-bootcamp/final-project-rusydiyusof"
  tags = {
    Name = "devops-bootcamp-final-project-rusydiyusof"
  }
}

data "aws_iam_policy_document" "ecr_push_docker_image" {
  statement {
    sid       = "ECRAuth"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "ECRPushDockerImage"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage"
    ]
    resources = [aws_ecr_repository.fp_ecr_repo.arn]
  }
}

resource "aws_iam_role_policy" "ecr_push_docker_image" {
  name   = "ecr-push-docker-image"
  role   = aws_iam_role.github_actions.id
  policy = data.aws_iam_policy_document.ecr_push_docker_image.json
}