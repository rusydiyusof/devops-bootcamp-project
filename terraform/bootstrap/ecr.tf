resource "aws_ecr_repository" "fp_ecr_repo" {
  name = "devops-bootcamp/final-project-rusydiyusof"
  tags = {
    Name = "devops-bootcamp-final-project-rusydiyusof"
  }
}