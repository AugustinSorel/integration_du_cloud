resource "openstack_compute_instance_v2" "web" {
  count = var.instance_count

  name            = "${var.prefix}-web-${count.index}"
  image_name      = var.image_name
  flavor_name     = var.flavor_name
  security_groups = [openstack_networking_secgroup_v2.web.name]
  user_data       = templatefile("${path.module}/cloud-init.yaml.tftpl", { prefix = var.prefix })

  network {
    uuid = ovh_cloud_network_private_vrack.net.id
  }

  # La sortie Internet doit etre operationnelle avant l'installation de nginx.
  depends_on = [ovh_cloud_gateway.gw, openstack_networking_secgroup_rule_v2.egress]
}

# Ne pas appliquer avant C5 : cloud-init attend le volume au premier demarrage.
# TODO (étape C5) : un volume de var.volume_size Go par instance, attaché à celle-ci.
# Ressources utiles : openstack_blockstorage_volume_v3, openstack_compute_volume_attach_v2
