import QtQuick
import Quickshell

// Glass folder or sheet of paper; pictures show themselves.
Item {
    id: root
    property bool folder
    property string suffix
    property string path
    readonly property bool picture: !folder && kinds["image-x-generic"].includes(suffix)
    readonly property var kinds: ({
        "image-x-generic": ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp"],
        "text-x-script": ["qml", "js", "ts", "tsx", "jsx", "py", "rs", "c", "h", "cpp", "hpp", "cs", "go", "java", "kt", "dart", "lua", "luau", "sh", "zsh", "css", "scss", "html", "json", "toml", "yaml", "yml", "kdl", "xml", "sql", "frag", "vert", "patch", "vue", "svelte", "rb", "php"],
        "application-pdf": ["pdf", "epub"],
        "audio-x-generic": ["mp3", "flac", "wav", "ogg", "opus", "m4a", "aac", "mid"],
        "video-x-generic": ["mp4", "mkv", "webm", "mov", "avi"],
        "package-x-generic": ["zip", "tar", "gz", "xz", "zst", "bz2", "7z", "rar", "deb", "rpm", "appimage", "snap", "iso", "jar", "apk"],
        "font-x-generic": ["ttf", "otf", "woff", "woff2"],
        "x-office-document": ["doc", "docx", "odt"], "x-office-spreadsheet": ["xls", "xlsx", "ods", "csv"], "x-office-presentation": ["ppt", "pptx", "odp"],
        "text-x-generic": ["txt", "md", "log", "conf", "ini", "cfg", "rst", ""]
    })
    // The usual folders carry their own mark.
    readonly property string home: Quickshell.env("HOME")
    readonly property var marks: ({ "Desktop": "user-desktop", "Documents": "folder-documents", "Downloads": "folder-download", "Music": "folder-music", "Pictures": "folder-pictures", "Videos": "folder-videos", "Public": "folder-publicshare", "Templates": "folder-templates" })
    readonly property string art: folder ? "places/" + (path.slice(0, path.lastIndexOf("/")) === home && marks[path.slice(home.length + 1)] || (["Dev", "dev", "code", "src", "Projects", "projects"].includes(path.split("/").pop()) ? "folder-code" : ["Games", "games"].includes(path.split("/").pop()) ? "folder-games" : "folder"))
        : "mimetypes/" + (Object.keys(kinds).find(k => kinds[k].includes(suffix)) ?? "unknown")
    width: 76; height: 72

    Image {
        visible: thumb.status !== Image.Ready
        anchors.centerIn: parent
        width: 80; height: 80
        sourceSize: Qt.size(256, 256); mipmap: true
        source: Theme.art + root.art + ".png"
    }
    Image {
        id: thumb
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(152, 144)
        source: root.picture ? "file://" + root.path.split("/").map(encodeURIComponent).join("/") : ""
    }
}
