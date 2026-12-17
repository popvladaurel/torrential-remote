public class Server.Dialog : Granite.MessageDialog {
    public bool was_saved { get; private set; default = false; }

    public Dialog (Server.Model? server = null) {
        Object (
            primary_text: server == null ? "Connect to a Transmission server" : "Edit server settings",
            secondary_text: "Enter the server's Transmission RPC connection details.",
            image_icon: GLib.Icon.new_for_string ("network-server"),
            buttons: Gtk.ButtonsType.NONE
        );
        set_modal (true);
        add_buttons ("Cancel", Gtk.ResponseType.CANCEL, "Save", Gtk.ResponseType.ACCEPT, null);

        Gtk.Grid grid = new Gtk.Grid ();
        grid.set_column_spacing (12);
        grid.set_row_spacing (10);
        grid.margin = 12;

        Gtk.Entry name_entry = new Gtk.Entry ();
        name_entry.hexpand = true;
        Gtk.Entry host_entry = new Gtk.Entry ();
        host_entry.hexpand = true;
        host_entry.placeholder_text = "hostname or IP address";
        Gtk.SpinButton port_entry = new Gtk.SpinButton.with_range (1, 65535, 1);
        port_entry.value = 9091;
        port_entry.tooltip_text = "Transmission RPC port (usually 9091).";
        Gtk.Entry path_entry = new Gtk.Entry ();
        path_entry.hexpand = true;
        path_entry.text = "/transmission/rpc";
        Gtk.Entry username_entry = new Gtk.Entry ();
        username_entry.hexpand = true;
        Gtk.Entry password_entry = new Gtk.Entry ();
        password_entry.hexpand = true;
        password_entry.visibility = false;

        if (server != null) {
            name_entry.text = server.name;
            host_entry.text = server.host;
            int port = int.parse (server.port);
            if (port >= 1 && port <= 65535)
                port_entry.value = port;
            path_entry.text = server.path;
            username_entry.text = server.user;
            password_entry.text = server.pass;
        }

        attach_field (grid, "Name", name_entry, 0);
        attach_field (grid, "Host", host_entry, 1);
        attach_field (grid, "Port", port_entry, 2);
        attach_field (grid, "RPC path", path_entry, 3);
        attach_field (grid, "Username", username_entry, 4);
        attach_field (grid, "Password", password_entry, 5);

        custom_bin.add (grid);
        Gtk.Widget save_button = get_widget_for_response (Gtk.ResponseType.ACCEPT);
        save_button.can_default = true;
        if (server != null) {
            save_button.sensitive = false;
            name_entry.changed.connect (() => update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            ));
            host_entry.changed.connect (() => update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            ));
            port_entry.value_changed.connect (() => update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            ));
            path_entry.changed.connect (() => update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            ));
            username_entry.changed.connect (() => update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            ));
            password_entry.changed.connect (() => update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            ));
            update_save_sensitivity (
                save_button, server, name_entry, host_entry, port_entry, path_entry,
                username_entry, password_entry
            );
        }
        set_default_response (Gtk.ResponseType.ACCEPT);
        grid.show_all ();

        if (run () == Gtk.ResponseType.ACCEPT) {
            string chosen_path = path_entry.text.strip ();
            if (chosen_path == "")
                chosen_path = "/transmission/rpc";
            Server.Model new_server = new Server.Model.for_saving (
                name_entry.text, host_entry.text, port_entry.get_value_as_int ().to_string (),
                chosen_path, username_entry.text, password_entry.text,
                server == null ? true : server.auto
            );
            Server.Controller controller = new Server.Controller ();
            bool saved = server == null
                ? controller.save (new_server)
                : controller.update (server, new_server);
            if (!saved) {
                warning ("Could not save server configuration.");
            } else {
                was_saved = true;
                Client.Model probe = new Client.Model (new_server);
                probe.all ();
                if (probe.last_error != "") {
                    Gtk.MessageDialog error_dialog = new Gtk.MessageDialog (
                        this, Gtk.DialogFlags.MODAL, Gtk.MessageType.WARNING,
                        Gtk.ButtonsType.CLOSE, "%s", probe.last_error
                    );
                    error_dialog.run ();
                    error_dialog.destroy ();
                }
            }
        }
        destroy ();
    }

    private void update_save_sensitivity (Gtk.Widget save_button, Server.Model server,
                                          Gtk.Entry name_entry, Gtk.Entry host_entry,
                                          Gtk.SpinButton port_entry, Gtk.Entry path_entry,
                                          Gtk.Entry username_entry, Gtk.Entry password_entry) {
        save_button.sensitive =
            name_entry.text != server.name ||
            host_entry.text != server.host ||
            port_entry.get_value_as_int ().to_string () != server.port ||
            path_entry.text != server.path ||
            username_entry.text != server.user ||
            password_entry.text != server.pass;
    }

    private void attach_field (Gtk.Grid grid, string label_text, Gtk.Widget widget, int row) {
        Gtk.Label label = new Gtk.Label (label_text + ":");
        label.halign = Gtk.Align.END;
        grid.attach (label, 0, row, 1, 1);
        grid.attach (widget, 1, row, 1, 1);
    }
}
