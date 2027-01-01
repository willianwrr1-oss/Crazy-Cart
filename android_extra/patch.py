"""Aplica o atualizador no modelo de build Android do Godot."""
import pathlib, shutil
root = pathlib.Path('android/build'); extra = pathlib.Path('android_extra')
pkg = root / 'src/com/willian/crazycart'; pkg.mkdir(parents=True, exist_ok=True)
for n in ('CartUpdater.java', 'UpdateFileProvider.java'):
    shutil.copy(extra / n, pkg / n)
(root / 'res/xml').mkdir(parents=True, exist_ok=True)
shutil.copy(extra / 'cc_paths.xml', root / 'res/xml/cc_paths.xml')
man = root / 'AndroidManifest.xml'; s = man.read_text()
provider = '''<provider android:name="com.willian.crazycart.UpdateFileProvider"
            android:authorities="${applicationId}.updates" android:exported="false"
            android:grantUriPermissions="true">
            <meta-data android:name="android.support.FILE_PROVIDER_PATHS" android:resource="@xml/cc_paths" />
        </provider>
    </application>'''
assert '</application>' in s, 'manifesto inesperado'
man.write_text(s.replace('</application>', provider, 1))

# avisa ao jogo que a classe Java está neste build
v = pathlib.Path('scripts/version.gd'); t = v.read_text(encoding='utf-8'); assert 'const JAVA := false' in t, 'version.gd sem a marca JAVA'
v.write_text(t.replace('const JAVA := false', 'const JAVA := true'), encoding='utf-8')
