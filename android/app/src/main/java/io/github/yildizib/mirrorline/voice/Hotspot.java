package io.github.yildizib.mirrorline.voice;

import android.net.ConnectivityManager;
import android.net.IpPrefix;
import android.net.LinkProperties;
import android.net.Network;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.InterfaceAddress;
import java.net.NetworkInterface;
import java.net.SocketException;
import java.util.Enumeration;
import java.util.HashSet;
import java.util.Set;

/** The Wi-Fi AP is a downstream interface, not a client Network. */
public final class Hotspot {
    private Hotspot() {}

    public static InetAddress local(ConnectivityManager cm, InetAddress peer) {
        try {
            Set<String> upstream = new HashSet<>();
            for (Network network : cm.getAllNetworks()) {
                LinkProperties link = cm.getLinkProperties(network);
                if (link != null) upstream.add(link.getInterfaceName());
            }
            Enumeration<NetworkInterface> interfaces = NetworkInterface.getNetworkInterfaces();
            while (interfaces != null && interfaces.hasMoreElements()) {
                NetworkInterface iface = interfaces.nextElement();
                String name = iface.getName();
                // Samsung uses swlan0. Some devices reuse wlan0 in AP mode.
                if (!name.matches("(swlan|wlan|softap|ap|wifi)[0-9]+")
                        || upstream.contains(name)) continue;
                for (InterfaceAddress link : iface.getInterfaceAddresses()) {
                    InetAddress local = link.getAddress();
                    int prefix = link.getNetworkPrefixLength();
                    if (!(local instanceof Inet4Address) || !local.isSiteLocalAddress()
                            || prefix < 1 || prefix > 30) continue;
                    if (peer == null || (peer.isSiteLocalAddress() && !local.equals(peer)
                            && new IpPrefix(local, prefix).contains(peer))) return local;
                }
            }
        } catch (SocketException | SecurityException unavailable) {
            // Fall through to the regular Wi-Fi network.
        }
        return null;
    }
}
