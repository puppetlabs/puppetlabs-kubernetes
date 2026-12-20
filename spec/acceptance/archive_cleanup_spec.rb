# frozen_string_literal: true

require 'spec_helper_acceptance'

describe 'kubernetes class archive idempotency' do
  context 'with archive installs and checksums (default archive_cleanup => false)' do
    describe 'kubernetes class', :integration do
      before(:all) { change_target_host('controller') }
      after(:all) { reset_target_host }

      # fetch_ip_hostname_by_role returns an array of 3 elements [hostname, ipaddress, internal_ipaddress]
      int_ipaddr1 = fetch_ip_hostname_by_role('controller')[2]

      pp = <<-MANIFEST
        case $facts['os']['family'] {
          /^(RedHat|CentOS)$/:  {
            class {'kubernetes':
              kubernetes_version => '1.28.15',
              kubernetes_package_version => '1.28.15',
              kubernetes_yum_baseurl => 'https://pkgs.k8s.io/core:/stable:/v1.28/rpm/',
              kubernetes_yum_gpgkey => 'https://pkgs.k8s.io/core:/stable:/v1.28/rpm/repodata/repomd.xml.key',
              controller_address => "#{int_ipaddr1}:6443",
              container_runtime => 'cri_containerd',
              manage_docker => false,
              controller => true,
              schedule_on_controller => true,
              environment  => ['HOME=/root', 'KUBECONFIG=/etc/kubernetes/admin.conf'],
              ignore_preflight_errors => ['NumCPU','ExternalEtcdVersion'],
              cgroup_driver => 'systemd',
              service_cidr => '10.138.0.0/12',
              containerd_version => '2.3.8',
              containerd_install_method => 'archive',
              containerd_archive => 'containerd-2.3.8-linux-amd64.tar.gz',
              containerd_source => 'https://github.com/containerd/containerd/releases/download/v2.3.8/containerd-2.3.8-linux-amd64.tar.gz',
              containerd_archive_checksum => '71ff9e76ddf3091f3e8a19dac67a13ebdaa2c3c6d1202b582d30321208fe6597',
              runc_source => 'https://github.com/opencontainers/runc/releases/download/v1.5.3/runc.amd64',
              runc_source_checksum => '50dcc0b257d724fe07f3852c2dda52340223f038227c7572644eec870741223e',
              manage_etcd => true,
              etcd_install_method => 'wget',
              etcd_version => '3.5.21',
              etcd_archive => 'etcd-v3.5.21-linux-amd64.tar.gz',
              etcd_source => 'https://github.com/etcd-io/etcd/releases/download/v3.5.21/etcd-v3.5.21-linux-amd64.tar.gz',
              etcd_archive_checksum => 'adddda4b06718e68671ffabff2f8cee48488ba61ad82900e639d108f2148501c',
            }
          }
          /^(Debian|Ubuntu)$/: {
            class {'kubernetes':
              kubernetes_version => '1.28.15',
              kubernetes_package_version => '1.28.15-1.1',
              kubernetes_apt_location => 'https://pkgs.k8s.io/core:/stable:/v1.28/deb/',
              kubernetes_apt_repos => ' ',
              kubernetes_apt_release => ' /',
              kubernetes_key_source => 'https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key',
              controller_address => "#{int_ipaddr1}:6443",
              container_runtime => 'cri_containerd',
              controller => true,
              schedule_on_controller => true,
              environment  => ['HOME=/root', 'KUBECONFIG=/etc/kubernetes/admin.conf'],
              ignore_preflight_errors => ['NumCPU','ExternalEtcdVersion'],
              containerd_version => '2.3.8',
              containerd_install_method => 'archive',
              containerd_archive => 'containerd-2.3.8-linux-amd64.tar.gz',
              containerd_source => 'https://github.com/containerd/containerd/releases/download/v2.3.8/containerd-2.3.8-linux-amd64.tar.gz',
              containerd_archive_checksum => '71ff9e76ddf3091f3e8a19dac67a13ebdaa2c3c6d1202b582d30321208fe6597',
              runc_source => 'https://github.com/opencontainers/runc/releases/download/v1.5.3/runc.amd64',
              runc_source_checksum => '50dcc0b257d724fe07f3852c2dda52340223f038227c7572644eec870741223e',
              manage_etcd => true,
              etcd_install_method => 'wget',
              etcd_version => '3.5.21',
              etcd_archive => 'etcd-v3.5.21-linux-amd64.tar.gz',
              etcd_source => 'https://github.com/etcd-io/etcd/releases/download/v3.5.21/etcd-v3.5.21-linux-amd64.tar.gz',
              etcd_archive_checksum => 'adddda4b06718e68671ffabff2f8cee48488ba61ad82900e639d108f2148501c',
            }
          }
          default:  {
            class {'kubernetes': } # any other OS are not supported
        }
      }
      MANIFEST

      it 'installs the archives' do
        apply_manifest(pp, expect_changes: true)
      end

      it 'keeps the downloaded containerd and etcd archives (cleanup => false)' do
        run_shell('test -f /var/tmp/puppetlabs-kubernetes/containerd-2.3.8-linux-amd64.tar.gz')
        run_shell('test -f /var/tmp/puppetlabs-kubernetes/etcd-v3.5.21-linux-amd64.tar.gz')
      end

      it 'is idempotent on the second apply (no corrective changes)' do
        apply_manifest(pp, catch_changes: true)
      end
    end
  end
end
