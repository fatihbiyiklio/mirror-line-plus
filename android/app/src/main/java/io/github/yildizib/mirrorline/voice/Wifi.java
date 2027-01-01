package io.github.yildizib.mirrorline.voice;

import android.content.Context;
import android.net.*;
import android.security.keystore.*;
import java.io.IOException;
import java.net.*;
import java.security.*;
import java.security.cert.X509Certificate;
import java.security.spec.ECGenParameterSpec;
import javax.net.ssl.*;

final class Wifi {
    final Network network;
    final InetAddress local;
    final LinkProperties properties;
    static Socket voiceSocket(Context context, InetAddress peer, String controlPeer) throws IOException {
        ConnectivityManager cm = context.getSystemService(ConnectivityManager.class);
        InetAddress ap = Hotspot.local(cm, peer);
        if (ap != null) {
            // A signed invitation alone cannot select another hotspot client.
            if (!peer.getHostAddress().equals(controlPeer)) {
                throw new IOException("Ses adresi eşleşen telefonla uyuşmuyor.");
            }
            Socket socket = new Socket();
            try {
                socket.bind(new InetSocketAddress(ap, 0));
                android.util.Log.i("MirrorLineAudio", "Voice route: local hotspot");
                return socket;
            } catch (IOException | RuntimeException e) {
                socket.close();
                throw e;
            }
        }
        Wifi wifi = new Wifi(context);
        if (!wifi.sameLan(peer)) throw new IOException("Aynı Wi-Fi ağı gerekli.");
        return wifi.network.getSocketFactory().createSocket();
    }

    Wifi(Context context) throws IOException {
        ConnectivityManager cm = context.getSystemService(ConnectivityManager.class);
        Network found = null;
        InetAddress addr = null;
        LinkProperties props = null;
        for (Network net : cm.getAllNetworks()) {
            NetworkCapabilities caps = cm.getNetworkCapabilities(net);
            if (caps == null || !caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
                    || caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) continue;
            LinkProperties lp = cm.getLinkProperties(net);
            if (lp == null) continue;
            for (LinkAddress route : lp.getLinkAddresses()) {
                InetAddress ip = route.getAddress();
                if (ip instanceof Inet4Address && ip.isSiteLocalAddress()) {
                    addr = ip; found = net; props = lp; break;
                }
            }
            if (found != null) break;
        }
        if (addr == null) throw new IOException("Özel IPv4 adresi olan bir Wi-Fi ağına bağlan.");
        local = addr; network = found; properties = props;
    }
    boolean sameLan(InetAddress peer) {
        for (LinkAddress a : properties.getLinkAddresses()) {
            if (a.getAddress().equals(local))
                return new IpPrefix(local, a.getPrefixLength()).contains(peer);
        }
        return false;
    }
    static final class Identity {
        final SSLContext tls;
        final byte[] pin;
        Identity() throws Exception { this("voice-lan", true); }
        Identity(String alias, boolean rotate) throws Exception {
            KeyStore keys = KeyStore.getInstance("AndroidKeyStore");
            keys.load(null);
            // Each invitation has a new key. Conscrypt supplies a pre-hashed TLS
            // transcript to AndroidKeyStore, so the key must accept that input.
            if (rotate || !keys.containsAlias(alias)) {
                KeyPairGenerator gen = KeyPairGenerator.getInstance("EC", "AndroidKeyStore");
                gen.initialize(new KeyGenParameterSpec.Builder(alias,
                        KeyProperties.PURPOSE_SIGN | KeyProperties.PURPOSE_VERIFY)
                        .setAlgorithmParameterSpec(new ECGenParameterSpec("secp256r1"))
                        .setDigests(KeyProperties.DIGEST_NONE,KeyProperties.DIGEST_SHA256,KeyProperties.DIGEST_SHA384,
                                KeyProperties.DIGEST_SHA512).build());
                gen.generateKeyPair();
            }
            pin = Link.digest((X509Certificate)keys.getCertificate(alias));
            // The desktop identity must never be used for ephemeral handset calls.
            final PrivateKey key = (PrivateKey)keys.getKey(alias, null);
            final X509Certificate cert = (X509Certificate)keys.getCertificate(alias);
            X509ExtendedKeyManager manager = new X509ExtendedKeyManager() {
                public String[] getClientAliases(String t,Principal[] p){return null;}
                public String chooseClientAlias(String[] t,Principal[] p,Socket s){return null;}
                public String[] getServerAliases(String t,Principal[] p){
                    return t.startsWith("EC") ? new String[]{alias} : null;
                }
                public String chooseServerAlias(String t,Principal[] p,Socket s){
                    return t.startsWith("EC") ? alias : null;
                }
                public String chooseEngineServerAlias(String t,Principal[] p,SSLEngine e){
                    return chooseServerAlias(t,p,null);
                }
                public X509Certificate[] getCertificateChain(String a){
                    return alias.equals(a) ? new X509Certificate[]{cert} : null;
                }
                public PrivateKey getPrivateKey(String a){return alias.equals(a) ? key : null;}
            };
            tls = SSLContext.getInstance("TLS");
            tls.init(new KeyManager[]{manager}, null, new SecureRandom());
        }
    }
}
