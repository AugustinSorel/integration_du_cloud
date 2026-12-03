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

# TODO : ajouter s3_bucket, s3_endpoint, s3_access_key_id et s3_secret_access_key (sensible !).
