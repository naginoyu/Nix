# kzmnoMacBook-Air（KK-MBA）だけの設定
{
  # DNS は kzm-pi の AdGuard Home を Tailscale IP で使う。
  # 持ち出す端末なので LAN の 192.168.0.124 は入れない（外では届かずタイムアウトを待つ）。
  # Tailscale が切れていると名前解決できない。予備にルーターを足すと広告が漏れるので足さない。
  # ルーターの DHCP には触れず、この端末だけを AdGuard Home に向ける（家族の端末には影響させない）。
  networking.knownNetworkServices = [ "Wi-Fi" ];
  networking.dns = [ "100.72.111.82" ];
}
