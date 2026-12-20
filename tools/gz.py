# Compresse chaque modeles/*.bin en modeles/*.bin.gz (le jeu charge le .gz, 2 fois plus léger).
# À relancer après chaque modèle ajouté ou modifié : python3 tools/gz.py
import glob,gzip,os
n=0
for f in sorted(glob.glob('modeles/*.bin')):
    b=open(f,'rb').read();z=gzip.compress(b,9,mtime=0);g=f+'.gz'
    if not os.path.exists(g) or open(g,'rb').read()!=z:open(g,'wb').write(z);n+=1
for g in glob.glob('modeles/*.bin.gz'):
    if not os.path.exists(g[:-3]):os.remove(g)
print(n,'fichier(s) compressé(s)')
