resource "ovh_cloud_storage_object_bucket" "assets" {
  service_name = var.ovh_project_id
  name         = "${var.prefix}-assets-${substr(var.ovh_project_id, 0, 8)}"
  region       = var.s3_region
  encryption   = { algorithm = "AES256" }
}

resource "ovh_cloud_project_user" "assets" {
  service_name = var.ovh_project_id
  description  = "${var.prefix} : acces au bucket applicatif"
  role_names   = ["objectstore_operator"]
}

resource "ovh_cloud_project_user_s3_credential" "assets" {
  service_name = var.ovh_project_id
  user_id      = ovh_cloud_project_user.assets.id
}

resource "ovh_cloud_project_user_s3_policy" "assets" {
  service_name = var.ovh_project_id
  user_id      = ovh_cloud_project_user.assets.id
  policy = jsonencode({
    Statement = [
      {
        Sid    = "BucketAccess"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation",
          "s3:ListBucketMultipartUploads",
        ]
        Resource = ["arn:aws:s3:::${ovh_cloud_storage_object_bucket.assets.name}"]
      },
      {
        Sid    = "ObjectAccess"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListMultipartUploadParts",
          "s3:AbortMultipartUpload",
        ]
        Resource = ["arn:aws:s3:::${ovh_cloud_storage_object_bucket.assets.name}/*"]
      },
    ]
  })
}
