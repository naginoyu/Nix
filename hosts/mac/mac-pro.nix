# kzmnoMac-Pro（KK-Mac）だけの設定
{
  # DNS は kzm-pi の AdGuard Home。自宅に据え置きなので、LAN と Tailscale の 2 経路を指定し、
  # Tailscale が切れても LAN 経由で引けるようにする（どちらも同じ AdGuard Home なので広告は漏れない）。
  # ルーターの DHCP には触れず、この端末だけを AdGuard Home に向ける（家族の端末には影響させない）。
  networking.knownNetworkServices = [ "Ethernet" ];
  networking.dns = [
    "192.168.0.124"
    "100.72.111.82"
  ];
}
