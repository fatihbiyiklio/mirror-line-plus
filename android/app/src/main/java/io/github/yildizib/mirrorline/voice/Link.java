package io.github.yildizib.mirrorline.voice;

import javax.net.ssl.*;
import java.io.*;
import java.net.*;
import java.security.*;
import java.security.cert.CertificateException;
import java.security.cert.X509Certificate;
import java.util.Base64;

// A new invitation is created for each attempt. TLS authenticates the host;
// the random QR token authenticates the other device inside that channel.
final class Link {
    static final int FRAME = 640; // 20 ms of mono PCM16 at 16 kHz
    private static final int MAGIC = 0x4d4c5601;
    static final class Invitation {
        final InetAddress ip;
        final int port;
        final byte[] pin, token;

        Invitation(InetAddress ip, int port, byte[] pin, byte[] token) {
            if (!(ip instanceof Inet4Address) || !ip.isSiteLocalAddress()
                    || port < 1024 || port > 65535 || pin.length != 32 || token.length != 32)
                throw new IllegalArgumentException("Geçersiz ağ veya kod");
            this.ip = ip;
            this.port = port;
            this.pin = pin.clone();
            this.token = token.clone();
        }
        String encode() {
            Base64.Encoder e = Base64.getUrlEncoder().withoutPadding();
            return "MLS1:" + ip.getHostAddress() + ":" + port + ":"
                    + e.encodeToString(pin) + ":" + e.encodeToString(token);
        }
        static Invitation parse(String s) throws IOException {
            if (s == null || s.length() > 160) throw new IOException("QR okunamadı");
            String[] p = s.split(":", -1);
            if (p.length != 5 || !p[0].equals("MLS1")
                    || !p[1].matches("[0-9]{1,3}(\\.[0-9]{1,3}){3}")
                    || !p[2].matches("[0-9]{4,5}")) throw new IOException("MirrorLine Ses QR kodu gerekli");
            String[] octets = p[1].split("\\.");
            byte[] address = new byte[4];
            for (int i = 0; i < 4; ++i) {
                int value = Integer.parseInt(octets[i]);
                if (value > 255) throw new IOException("Adres geçersiz");
                address[i] = (byte) value;
            }
            Base64.Decoder d = Base64.getUrlDecoder();
            return new Invitation(InetAddress.getByAddress(address), Integer.parseInt(p[2]),
                    d.decode(p[3]), d.decode(p[4]));
        }
    }
    static byte[] digest(X509Certificate cert) throws GeneralSecurityException {
        return MessageDigest.getInstance("SHA-256").digest(cert.getEncoded());
    }
    static SSLContext client(byte[] expected) throws GeneralSecurityException {
        SSLContext tls = SSLContext.getInstance("TLS");
        tls.init(null, new TrustManager[]{new X509TrustManager() {
            public X509Certificate[] getAcceptedIssuers() { return new X509Certificate[0]; }
            public void checkClientTrusted(X509Certificate[] c, String a) throws CertificateException {
                throw new CertificateException();
            }
            public void checkServerTrusted(X509Certificate[] c, String a) throws CertificateException {
                try {
                    if (c == null || c.length < 1 || !MessageDigest.isEqual(digest(c[0]), expected))
                        throw new CertificateException("Sertifika uyuşmuyor");
                } catch (GeneralSecurityException x) { throw new CertificateException(x); }
            }
        }}, new SecureRandom());
        return tls;
    }
    static SSLSocket secure(Socket raw, SSLContext ctx, boolean host, Invitation inv)
            throws Exception {
        raw.setTcpNoDelay(true);
        raw.setSoTimeout(8000);
        SSLSocket s = (SSLSocket) ctx.getSocketFactory().createSocket(raw,
                raw.getInetAddress().getHostAddress(), raw.getPort(), true);
        s.setUseClientMode(!host);
        s.setEnabledProtocols(new String[]{"TLSv1.3"});
        s.setSoTimeout(8000);
        s.startHandshake();
        DataInputStream in = new DataInputStream(s.getInputStream());
        DataOutputStream out = new DataOutputStream(s.getOutputStream());
        if (host) {
            if (in.readInt() != MAGIC) throw new IOException("Sürüm uyuşmuyor");
            byte[] auth = new byte[32];
            in.readFully(auth);
            if (!MessageDigest.isEqual(inv.token, auth)) throw new IOException("Kod hatalı");
            out.writeInt(MAGIC);
            out.flush();
        } else {
            if (!MessageDigest.isEqual(digest((X509Certificate)s.getSession().getPeerCertificates()[0]),inv.pin))
                throw new CertificateException();
            out.writeInt(MAGIC);
            out.write(inv.token);
            out.flush();
            if (in.readInt() != MAGIC) throw new IOException("Eşleşme onaylanmadı");
        }
        return s;
    }
    static int peak(byte[] frame) {
        int max = 0;
        for (int i = 0; i < frame.length; i += 2)
            max = Math.max(max, Math.abs((frame[i] & 255) | (frame[i+1] << 8)));
        return max;
    }
    static int ready(InputStream in, OutputStream out, boolean armed) throws IOException {
        out.write(armed ? 1 : 0);
        out.flush();
        int peer = in.read();
        if (peer < 0 || peer > 1) throw new EOFException("Eş ayrıldı");
        return peer;
    }
}
