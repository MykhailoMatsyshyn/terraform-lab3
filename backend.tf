terraform {
  backend "s3" {
    bucket       = "tf-state-lab3-matsyshyn-mykhailo-11"
    key          = "env/dev/var11.tfstate"
    region       = "eu-central-1"
    encrypt      = true
    use_lockfile = true
  }
}
