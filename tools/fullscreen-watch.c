// Prints 1 while a visible fullscreen window covers the given monitor, else 0.
// Sleeps in XNextEvent between window changes, so it costs nothing during a game.
#include <X11/Xatom.h>
#include <X11/Xlib.h>
#include <stdio.h>
#include <stdlib.h>

static Display *dpy;
static Atom clients, state, fullscreen, hidden;

static int ignore_error(Display *d, XErrorEvent *e) { (void)d; (void)e; return 0; }

static unsigned long *get(Window w, Atom prop, Atom type, unsigned long *n) {
    Atom t; int f; unsigned long left; unsigned char *data = NULL;
    *n = 0;
    if (XGetWindowProperty(dpy, w, prop, 0, 4096, False, type, &t, &f, n, &left, &data) != Success) return NULL;
    return (unsigned long *)data;
}

static int covers(Window w, int cx, int cy) {
    unsigned long n; int fs = 0, hid = 0;
    unsigned long *s = get(w, state, XA_ATOM, &n);
    for (unsigned long i = 0; i < n; i++) { fs |= s[i] == fullscreen; hid |= s[i] == hidden; }
    if (s) XFree(s);
    if (!fs || hid) return 0;
    XWindowAttributes a; int x, y; Window child;
    if (!XGetWindowAttributes(dpy, w, &a)) return 0;
    if (!XTranslateCoordinates(dpy, w, DefaultRootWindow(dpy), 0, 0, &x, &y, &child)) return 0;
    return cx >= x && cx < x + a.width && cy >= y && cy < y + a.height;
}

int main(int argc, char **argv) {
    if (argc != 5 || !(dpy = XOpenDisplay(NULL))) return 1;
    int cx = atoi(argv[1]) + atoi(argv[3]) / 2, cy = atoi(argv[2]) + atoi(argv[4]) / 2, last = -1;
    Window root = DefaultRootWindow(dpy);
    XSetErrorHandler(ignore_error);  // windows can vanish between listing and reading
    clients = XInternAtom(dpy, "_NET_CLIENT_LIST_STACKING", False);
    state = XInternAtom(dpy, "_NET_WM_STATE", False);
    fullscreen = XInternAtom(dpy, "_NET_WM_STATE_FULLSCREEN", False);
    hidden = XInternAtom(dpy, "_NET_WM_STATE_HIDDEN", False);
    XSelectInput(dpy, root, PropertyChangeMask);
    for (;;) {
        unsigned long n; int now = 0;
        unsigned long *w = get(root, clients, XA_WINDOW, &n);
        for (unsigned long i = 0; i < n; i++) {
            XSelectInput(dpy, w[i], PropertyChangeMask | StructureNotifyMask);
            now |= covers(w[i], cx, cy);
        }
        if (w) XFree(w);
        if (now != last) { printf("%d\n", last = now); fflush(stdout); }
        XEvent e;
        do XNextEvent(dpy, &e);
        while (!(e.type == ConfigureNotify || (e.type == PropertyNotify && (e.xproperty.atom == clients || e.xproperty.atom == state))));
    }
}
