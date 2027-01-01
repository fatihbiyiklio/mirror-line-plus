package io.github.yildizib.mirrorline.voice;

import java.io.*;
import java.math.BigInteger;
import javax.net.ssl.SSLSocket;
import org.bouncycastle.crypto.agreement.jpake.*;

// Shared between Android and Windows. J-PAKE confirms the short code within
// TLS before sending any credential. Both roles bind to the full leaf digest.
public final class Pairing {
    private Pairing(){}
    public static final String ALPHABET="ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    public static final int DISCOVERY=45683;
    private static void send(DataOutputStream out,BigInteger... numbers)throws IOException {
        for(BigInteger n:numbers){
            byte[] b=n.toByteArray();
            out.writeShort(b.length);
            out.write(b);
        }
        out.flush();
    }
    private static BigInteger next(DataInputStream in)throws IOException{
        int length=in.readUnsignedShort();
        if(length<1||length>385)throw new IOException("Bad field length");
        byte[] bytes=new byte[length];
        in.readFully(bytes);
        return new BigInteger(bytes);
    }
    private static BigInteger[] proof(DataInputStream in)throws IOException{
        return new BigInteger[]{next(in),next(in)};
    }
    public static void verify(SSLSocket socket,boolean phone,String code,String leaf)throws Exception {
        verify(new DataInputStream(socket.getInputStream()),new DataOutputStream(socket.getOutputStream()),phone,code,leaf);
    }
    public static void verify(DataInputStream in,DataOutputStream out,boolean phone,String code,String leaf)throws Exception {
        if(code.length()!=8||!leaf.matches("[0-9A-F]{64}"))throw new IOException();
        String server="MirrorLine-1-phone-"+leaf, client="MirrorLine-1-windows-"+leaf;
        String other=phone?client:server;
        JPAKEParticipant self=new JPAKEParticipant(phone?server:client,code.toCharArray());
        JPAKERound1Payload one=self.createRound1PayloadToSend();
        BigInteger[] x=one.getKnowledgeProofForX1(),y=one.getKnowledgeProofForX2();
        send(out,one.getGx1(),one.getGx2(),x[0],x[1],y[0],y[1]);
        self.validateRound1PayloadReceived(new JPAKERound1Payload(other,next(in),next(in),proof(in),proof(in)));
        JPAKERound2Payload two=self.createRound2PayloadToSend();
        BigInteger[] z=two.getKnowledgeProofForX2s();
        send(out,two.getA(),z[0],z[1]);
        self.validateRound2PayloadReceived(new JPAKERound2Payload(other,next(in),proof(in)));
        BigInteger key=self.calculateKeyingMaterial();
        send(out,self.createRound3PayloadToSend(key).getMacTag());
        self.validateRound3PayloadReceived(new JPAKERound3Payload(other,next(in)),key);
    }
}
