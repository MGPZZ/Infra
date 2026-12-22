terraform {
  required_version = ">= 1.10"

  backend "s3" {
    use_lockfile = true
    encrypt      = true
  }
}
