# HTTPWall from its signed repository (apt or dnf), its configuration and services.
# Pillar httpwall: channel (stable or beta), version (empty: newest), config (the whole httpwall.toml, optional).
{%- set hw = salt['pillar.get']('httpwall', {}) %}
{%- set channel = hw.get('channel', 'stable') %}
{%- set version = hw.get('version', '') %}
{%- set apt_url = hw.get('apt_url', 'https://apt.httpwall.com') %}
{%- set rpm_url = hw.get('rpm_url', 'https://rpm.httpwall.com') %}

{%- if grains['os_family'] == 'Debian' %}
httpwall-key:
  file.managed:
    - name: /usr/share/keyrings/httpwall.gpg
    - source: {{ apt_url }}/httpwall.gpg
    - source_hash: sha256={{ hw.get('keyring_sha256', '4833c4be0401b63592014e5d6e98f1e7a1024356c0c3ad0f2bac0a6722eb652c') }}
    - mode: '0644'
httpwall-repo:
  pkgrepo.managed:
    - name: deb [signed-by=/usr/share/keyrings/httpwall.gpg] {{ apt_url }} {{ channel }} main
    - file: /etc/apt/sources.list.d/httpwall.list
    - require: [file: httpwall-key]
{%- elif grains['os_family'] == 'RedHat' %}
httpwall-key:
  file.managed:
    - name: /etc/pki/rpm-gpg/RPM-GPG-KEY-httpwall
    - source: {{ rpm_url }}/httpwall.asc
    - source_hash: sha256={{ hw.get('key_asc_sha256', 'cf27ce9ede5d59b7e53344119b867b9cf61c5b14ba8b8f0476097b69efe7b67c') }}
    - mode: '0644'
httpwall-repo:
  pkgrepo.managed:
    - name: httpwall-{{ channel }}
    - humanname: HTTPWall ({{ channel }})
    - baseurl: {{ rpm_url }}/{{ channel }}/$basearch
    - gpgcheck: 1
    - repo_gpgcheck: 1
    - gpgkey: file:///etc/pki/rpm-gpg/RPM-GPG-KEY-httpwall
    - require: [file: httpwall-key]
{%- endif %}

httpwall:
  pkg.{{ 'installed' if version else 'latest' }}:
    {%- if version %}
    - version: {{ version ~ '-1' if grains['os_family'] == 'Debian' else version }}
    {%- endif %}
    - refresh: true
    - require: [pkgrepo: httpwall-repo]

{%- if hw.get('config') %}
httpwall-config:
  file.managed:
    - name: /etc/httpwall/httpwall.toml
    - contents_pillar: httpwall:config
    - user: root
    - group: httpwall
    - mode: '0640'
    - check_cmd: /usr/bin/httpwall config check --file
    - require: [pkg: httpwall]
{%- endif %}

{%- for unit in ['httpwall-firewall', 'httpwall'] %}
{{ unit }}-service:
  service.running:
    - name: {{ unit }}
    - enable: true
    - require: [pkg: httpwall]
    {%- if unit == 'httpwall' and hw.get('config') %}
    - watch: [file: httpwall-config]
    {%- endif %}
{%- endfor %}
