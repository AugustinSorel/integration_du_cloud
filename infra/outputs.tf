output "network_id" {
  description = "Identifiant du réseau privé (à retrouver avec `openstack network list`)."
  value       = ovh_cloud_network_private_vrack.net.id
}

output "app_url" {
  description = "URL HTTP publique du load balancer."
  value       = "http://${openstack_networking_floatingip_v2.web.address}/"

  depends_on = [openstack_networking_floatingip_associate_v2.web]
}

output "instances_private_ips" {
  description = "Adresses privees des instances web."
  value       = openstack_compute_instance_v2.web[*].access_ip_v4
}

output "s3_bucket" {
  description = "Nom du bucket applicatif."
  value       = ovh_cloud_storage_object_bucket.assets.name
}

output "s3_endpoint" {
  description = "Endpoint HTTPS du stockage objet S3 OVHcloud."
  value       = "https://s3.${lower(var.s3_region)}.io.cloud.ovh.net"
}

output "s3_access_key_id" {
  description = "Identifiant de la cle S3 applicative."
  value       = ovh_cloud_project_user_s3_credential.assets.access_key_id
  sensitive   = true
}

output "s3_secret_access_key" {
  description = "Secret de la cle S3 applicative."
  value       = ovh_cloud_project_user_s3_credential.assets.secret_access_key
  sensitive   = true
}
