import com.android.apksig.ApkSigner;
import com.android.apksig.ApkVerifier;
import java.io.File;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.cert.X509Certificate;
import java.util.List;

class SignDebug {
    // 빌드 폴더의 로컬 테스트용 키만 사용한다.
    public static void main(String[] args) throws Exception {
        var password = "android".toCharArray();
        var store = KeyStore.getInstance(new File("build/deps/debug.p12"), password);
        var key = (PrivateKey) store.getKey("androiddebugkey", password);
        var cert = (X509Certificate) store.getCertificate("androiddebugkey");
        var config = new ApkSigner.SignerConfig.Builder("debug", key, List.of(cert)).build();
        var apk = new File("build/android/ChimGame.apk");
        new ApkSigner.Builder(List.of(config))
            .setInputApk(new File("build/android/unsigned.apk"))
            .setOutputApk(apk).setV4SigningEnabled(false).setLibraryPageAlignmentBytes(16384)
            .build().sign();
        var result = new ApkVerifier.Builder(apk).build().verify();
        if (!result.isVerified() || !result.getSignerCertificates().contains(cert)) {
            throw new IllegalStateException(result.getErrors().toString());
        }
        System.out.println("APK 서명 검사 통과  v2=" + result.isVerifiedUsingV2Scheme()
            + "  v3=" + result.isVerifiedUsingV3Scheme());
    }
}
