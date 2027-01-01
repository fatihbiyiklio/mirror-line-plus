package io.github.yildizib.mirrorline.voice;

import android.annotation.SuppressLint;
import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.*;
import android.os.Build;
import android.os.ParcelUuid;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.*;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

/** Optional BLE signal only. The GATT server never receives any call or SMS data.
 * All state and Android callbacks are serialized on the application main looper. */
@SuppressLint("MissingPermission")
final class WakeGatt {
    private static final UUID SERVICE=UUID.fromString("34f4a091-2e43-4001-b941-38b06dc3b3e2");
    private static final UUID SIGNAL=UUID.fromString("34f4a092-2e43-4001-b941-38b06dc3b3e2");
    private static final UUID CCC=UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");
    private static final int OK=BluetoothGatt.GATT_SUCCESS, NO=BluetoothGatt.GATT_FAILURE;
    private static final SecureRandom random=new SecureRandom();
    private final Map<BluetoothDevice,byte[]> challenges=new HashMap<>();
    private final ArrayDeque<byte[]> queue=new ArrayDeque<>();
    private BluetoothDevice authenticated,subscriber;
    private BluetoothGattServer server;
    private BluetoothLeAdvertiser advertiser;
    private AdvertiseCallback advertising;
    private BluetoothGattCharacteristic signal;
    private byte[] key;
    private int epoch;
    private Context app;
    private boolean listening,sending;
    volatile String state="Kapalı";
    volatile boolean ready;

    static byte[] mac(byte[] key,String label,byte[] data,int length){
        try{
            Mac h=Mac.getInstance("HmacSHA256");
            h.init(new SecretKeySpec(key,"HmacSHA256"));
            h.update(label.getBytes(StandardCharsets.US_ASCII));
            return Arrays.copyOf(h.doFinal(data),length);
        }catch(java.security.GeneralSecurityException e){throw new IllegalStateException(e);}
    }
    static byte[] keyFor(String token){
        return mac(token.getBytes(StandardCharsets.US_ASCII),"MirrorLine BLE v1",new byte[0],32);
    }
    static byte[] nonce(){
        byte[] id=new byte[8];random.nextBytes(id);return id;
    }
    private byte[] signed(String label,byte[] id){
        byte[] bytes=Arrays.copyOf(id,20);
        System.arraycopy(mac(key,label,id,12),0,bytes,8,12);
        return bytes;
    }

    private final BroadcastReceiver power=new BroadcastReceiver(){
        @Override public void onReceive(Context ctx,Intent intent){
            int value=intent.getIntExtra(BluetoothAdapter.EXTRA_STATE,-1);
            if(key==null)return;
            if(value==BluetoothAdapter.STATE_ON)open();
            if(value==BluetoothAdapter.STATE_TURNING_OFF||value==BluetoothAdapter.STATE_OFF){
                closeRadio();state="Bluetooth kapalı";
            }
        }
    };
    void configure(Context ctx,byte[] value){
        Voice.main.post(()->{
            if(Arrays.equals(value,key)&&server!=null)return;
            closeRadio();
            if(listening){try{app.unregisterReceiver(power);}catch(Exception ignored){} listening=false;}
            app=ctx;key=value;state="Kapalı";
            if(value==null)return;
            try{
                IntentFilter filter=new IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED);
                if(Build.VERSION.SDK_INT>=33)app.registerReceiver(power,filter,Context.RECEIVER_EXPORTED);
                else app.registerReceiver(power,filter);
                listening=true;
                open();
            }catch(RuntimeException e){fail("Yakındaki cihazlar iznini kontrol et.");}
        });
    }
    private void closeRadio(){
        epoch++;ready=false;
        if(advertising!=null)try{advertiser.stopAdvertising(advertising);}catch(Exception ignored){}
        advertising=null;
        if(server!=null)try{server.close();}catch(Exception ignored){}
        server=null;challenges.clear();authenticated=subscriber=null;
        sending=false;queue.clear();
    }
    private void fail(String text){closeRadio();state=text;}
    private void open(){
        closeRadio();state="Başlatılıyor…";
        try{
            BluetoothManager manager=app.getSystemService(BluetoothManager.class);
            BluetoothAdapter adapter=manager==null?null:manager.getAdapter();
            if(adapter==null||!adapter.isEnabled()){state="Bluetooth kapalı";return;}
            advertiser=adapter.getBluetoothLeAdvertiser();
            if(advertiser==null){state="BLE yayını desteklenmiyor";return;}
            server=manager.openGattServer(app,new Callbacks(epoch));
            BluetoothGattService service=new BluetoothGattService(SERVICE,BluetoothGattService.SERVICE_TYPE_PRIMARY);
            signal=new BluetoothGattCharacteristic(SIGNAL,
                BluetoothGattCharacteristic.PROPERTY_NOTIFY|BluetoothGattCharacteristic.PROPERTY_READ|
                BluetoothGattCharacteristic.PROPERTY_WRITE,
                BluetoothGattCharacteristic.PERMISSION_READ|BluetoothGattCharacteristic.PERMISSION_WRITE);
            signal.addDescriptor(new BluetoothGattDescriptor(CCC,BluetoothGattDescriptor.PERMISSION_WRITE));
            service.addCharacteristic(signal);
            if(server==null||!server.addService(service))fail("Bluetooth hizmeti açılamadı");
        }catch(RuntimeException e){fail("Bluetooth ve Yakındaki cihazlar iznini kontrol et.");}
    }
    private void advertise(){
        if(advertising!=null||server==null)return;
        final int generation=epoch;
        advertising=new AdvertiseCallback(){
            @Override public void onStartSuccess(AdvertiseSettings settings){
                if(epoch==generation&&subscriber==null)state="iPhone bekleniyor";
            }
            @Override public void onStartFailure(int error){
                if(epoch==generation)fail("BLE yayını başlatılamadı ("+error+")");
            }
        };
        advertiser.startAdvertising(new AdvertiseSettings.Builder()
            .setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_BALANCED).setConnectable(true).build(),
            new AdvertiseData.Builder().addServiceUuid(new ParcelUuid(SERVICE)).setIncludeDeviceName(false).build(),
            advertising);
    }
    void pulse(byte[] id){
        Voice.main.post(()->{
            if(!ready||subscriber==null)return;
            if(queue.size()>=16)queue.removeFirst();
            queue.addLast(signed("event",id));
            drain();
        });
    }
    @SuppressWarnings("deprecation")
    private void drain(){
        if(sending||subscriber==null||queue.isEmpty())return;
        byte[] packet=queue.removeFirst();
        try {
            if(Build.VERSION.SDK_INT>=33){
                sending=server.notifyCharacteristicChanged(subscriber,signal,false,packet)==BluetoothStatusCodes.SUCCESS;
            }else{
                signal.setValue(packet);
                sending=server.notifyCharacteristicChanged(subscriber,signal,false);
            }
            if(!sending)fail("Bluetooth iletim hatası. Kapatıp yeniden aç.");
        }catch(RuntimeException e){fail("Bluetooth bağlantısı kesildi.");}
    }
    private final class Callbacks extends BluetoothGattServerCallback{
        final int generation;
        Callbacks(int value){generation=value;}
        void post(Runnable job){
            Voice.main.post(()->{
                if(generation!=epoch||server==null)return;
                try{job.run();}catch(RuntimeException e){fail("Bluetooth bağlantısını kontrol et.");}
            });
        }
        @Override public void onServiceAdded(int status,BluetoothGattService service){
            post(()->{if(status==OK)advertise();else fail("BLE hizmeti eklenemedi");});
        }
        @Override public void onConnectionStateChange(BluetoothDevice device,int status,int newState){
            post(()->{
                if(newState==BluetoothProfile.STATE_CONNECTED){
                    if(subscriber!=null&&!device.equals(subscriber)){server.cancelConnection(device);return;}
                    Voice.main.postDelayed(()->{
                        if(generation!=epoch||server==null||device.equals(subscriber))return;
                        try{server.cancelConnection(device);}catch(Exception ignored){}
                        challenges.remove(device);
                    },15000);
                }else if(newState==BluetoothProfile.STATE_DISCONNECTED){
                    challenges.remove(device);
                    if(device.equals(authenticated))authenticated=null;
                    if(device.equals(subscriber)){
                        subscriber=null;ready=false;sending=false;queue.clear();
                        state="iPhone bekleniyor"; advertise();
                    }
                }
            });
        }
        @Override public void onCharacteristicReadRequest(BluetoothDevice d,int req,int off,BluetoothGattCharacteristic c){
            post(()->{
                if(off!=0||!SIGNAL.equals(c.getUuid())||subscriber!=null){
                    server.sendResponse(d,req,NO,off,null);return;
                }
                byte[] id=nonce();challenges.put(d,id);
                server.sendResponse(d,req,OK,0,signed("source",id));
            });
        }
        @Override public void onCharacteristicWriteRequest(BluetoothDevice d,int req,BluetoothGattCharacteristic c,
                boolean prepared,boolean respond,int off,byte[] value){
            post(()->{
                byte[] id=challenges.remove(d);
                boolean ok=SIGNAL.equals(c.getUuid())&&!prepared&&off==0&&id!=null&&subscriber==null
                    &&MessageDigest.isEqual(mac(key,"phone",id,16),value);
                if(ok)authenticated=d;
                if(respond)server.sendResponse(d,req,ok?OK:NO,0,null);
            });
        }
        @Override public void onDescriptorWriteRequest(BluetoothDevice d,int req,BluetoothGattDescriptor descriptor,
                boolean prepared,boolean respond,int off,byte[] value){
            post(()->{
                boolean ok=CCC.equals(descriptor.getUuid())&&!prepared&&off==0&&d.equals(authenticated);
                if(ok&&Arrays.equals(value,BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE)){
                    subscriber=d;ready=true;state="iPhone bağlı";
                    if(advertising!=null){advertiser.stopAdvertising(advertising);advertising=null;}
                }else if(ok&&Arrays.equals(value,BluetoothGattDescriptor.DISABLE_NOTIFICATION_VALUE)){
                    subscriber=authenticated=null;ready=false;queue.clear();sending=false;
                    state="iPhone bekleniyor";advertise();
                }else ok=false;
                if(respond)server.sendResponse(d,req,ok?OK:NO,0,null);
            });
        }
        @Override public void onNotificationSent(BluetoothDevice d,int status){
            post(()->{if(d.equals(subscriber)){sending=false;drain();}});
        }
    }
}
