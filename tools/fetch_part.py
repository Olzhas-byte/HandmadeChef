"""Takes single files out of a big zip on the web without downloading all of it.
   python3 tools/fetch_part.py URL FOLDER FILE..."""
import io
import os
import sys
import urllib.request
import zipfile


class Remote(io.RawIOBase):
    def __init__(self, url):
        first = urllib.request.urlopen(urllib.request.Request(url, headers={"Range": "bytes=0-0"}))
        self.url = first.geturl()
        self.size = int(first.headers["Content-Range"].split("/")[1])
        self.at = 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.at

    def seek(self, offset, whence=0):
        self.at = offset + (0, self.at, self.size)[whence]
        return self.at

    def readinto(self, buffer):
        end = min(self.at + len(buffer), self.size) - 1
        if end < self.at:
            return 0
        request = urllib.request.Request(self.url, headers={"Range": f"bytes={self.at}-{end}"})
        data = urllib.request.urlopen(request).read()
        buffer[: len(data)] = data
        self.at += len(data)
        return len(data)


url, folder, *names = sys.argv[1:]
archive = zipfile.ZipFile(io.BufferedReader(Remote(url), 1 << 22))
for name in names:
    with open(os.path.join(folder, os.path.basename(name)), "wb") as file:
        file.write(archive.read(name))
    print("got", name)
