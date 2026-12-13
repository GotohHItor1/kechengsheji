import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;

/**
 * Minimal DB initializer for online-exam. Needs no mysql client,
 * only the MySQL JDBC driver jar on the classpath.
 *
 * usage:
 *   java -cp ".;C:\path\to\mysql-connector-java-5.1.46.jar" InitDb [host] [port] [user] [password] [sqlDir]
 *   add a 6th argument "reset" to DROP auth/exam first and rebuild from scratch
 */
public class InitDb {

    public static void main(String[] args) {
        String host = arg(args, 0, "127.0.0.1");
        String port = arg(args, 1, "3306");
        String user = arg(args, 2, "root");
        String pass = arg(args, 3, "123456");
        String dir  = arg(args, 4, ".");
        boolean reset = args.length > 5 && "reset".equalsIgnoreCase(args[5]);

        System.out.println("========================================");
        System.out.println(" online-exam DB init");
        System.out.println(" target  : " + host + ":" + port);
        System.out.println(" user    : " + user);
        System.out.println(" sql dir : " + dir);
        System.out.println(" mode    : " + (reset ? "RESET (drop auth/exam first)" : "INIT (keep existing data)"));
        System.out.println("========================================");

        try {
            Class.forName("com.mysql.jdbc.Driver");
        } catch (Throwable t) {
            System.out.println("[FATAL] MySQL JDBC driver not found on classpath.");
            System.out.println("        Put mysql-connector-java-5.1.46.jar into -cp, for example:");
            System.out.println("        java -cp \".;C:\\Users\\<you>\\.m2\\repository\\mysql\\mysql-connector-java\\5.1.46\\mysql-connector-java-5.1.46.jar\" InitDb");
            return;
        }

        String opts = "?useUnicode=true&characterEncoding=utf-8"
                + "&useSSL=false&serverTimezone=UTC"
                + "&allowPublicKeyRetrieval=true"
                + "&allowMultiQueries=true"
                + "&connectTimeout=5000&socketTimeout=120000";
        String serverUrl = "jdbc:mysql://" + host + ":" + port + "/" + opts;

        Connection conn = null;
        try {
            conn = DriverManager.getConnection(serverUrl, user, pass);
        } catch (SQLException e) {
            System.out.println("[FATAL] cannot connect to MySQL: " + e.getMessage());
            if (e.getErrorCode() == 1045) {
                System.out.println("        -> wrong user or password. Re-run with the real password:");
                System.out.println("           java -cp \"...\" InitDb " + host + " " + port + " " + user + " YOUR_PASSWORD");
            } else if (e.getErrorCode() == 0) {
                System.out.println("        -> MySQL service is not running on port " + port + ".");
            }
            return;
        }

        try {
            System.out.println("[1/5] connected: " + conn.getMetaData().getDatabaseProductVersion());

            if (reset) {
                System.out.println("[2/5] RESET: dropping databases auth / exam ...");
                exec(conn, "DROP DATABASE IF EXISTS `auth`");
                exec(conn, "DROP DATABASE IF EXISTS `exam`");
            } else {
                System.out.println("[2/5] create databases (existing data kept) ...");
            }
            exec(conn, "CREATE DATABASE IF NOT EXISTS `auth` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci");
            exec(conn, "CREATE DATABASE IF NOT EXISTS `exam` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci");

            System.out.println("[3/5] import sql files ...");
            importIfEmpty(host, port, opts, user, pass, "auth", "user", Paths.get(dir, "auth.sql"));
            importIfEmpty(host, port, opts, user, pass, "exam", "paper", Paths.get(dir, "exam.sql"));

            System.out.println("[4/5] verify ...");
            System.out.println("      databases : " + listDatabases(conn));
            System.out.println("      auth tables: " + count(conn, "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='auth'") + " (expected 13)");
            System.out.println("      exam tables: " + count(conn, "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='exam'") + " (expected 10)");
            System.out.println("      auth.user : " + count(conn, "SELECT COUNT(*) FROM auth.user") + " row(s)");
            System.out.println("      exam.paper: " + count(conn, "SELECT COUNT(*) FROM exam.paper") + " row(s)");
            System.out.println("      usernames : " + listUsers(conn));

            System.out.println("[5/5] DONE. Restart auth-service and exam-service, then log in with admin / 123456");
            System.out.println("========================================");
        } catch (SQLException e) {
            System.out.println("[FATAL] sql error: code=" + e.getErrorCode() + " " + e.getMessage());
        } catch (Exception e) {
            System.out.println("[FATAL] " + e.getClass().getSimpleName() + ": " + e.getMessage());
        } finally {
            if (conn != null) {
                try { conn.close(); } catch (SQLException ignored) { }
            }
        }
    }

    private static void importIfEmpty(String host, String port, String opts, String user, String pass,
                                      String database, String markerTable, Path file) throws Exception {
        if (!Files.exists(file)) {
            System.out.println("      [skip] file not found: " + file.toAbsolutePath());
            return;
        }
        String dbUrl = "jdbc:mysql://" + host + ":" + port + "/" + database + opts;
        Connection c = DriverManager.getConnection(dbUrl, user, pass);
        try {
            int existing = count(c, "SELECT COUNT(*) FROM information_schema.tables "
                    + "WHERE table_schema='" + database + "' AND table_name='" + markerTable + "'");
            int rows = 0;
            if (existing > 0) {
                rows = count(c, "SELECT COUNT(*) FROM `" + markerTable + "`");
            }
            if (existing > 0 && rows > 0) {
                System.out.println("      [skip] " + database + "." + markerTable + " already has " + rows + " row(s)");
                return;
            }
            exec(c, "SET SESSION sql_mode='NO_ENGINE_SUBSTITUTION'");
            exec(c, "SET NAMES utf8mb4");
            String sql = new String(Files.readAllBytes(file), StandardCharsets.UTF_8);
            if (sql.length() > 0 && sql.charAt(0) == '\uFEFF') {
                sql = sql.substring(1);
            }
            exec(c, sql);
            System.out.println("      [ok]   imported " + file.getFileName() + " -> " + database
                    + " (" + count(c, "SELECT COUNT(*) FROM `" + markerTable + "`") + " rows)");
        } finally {
            try { c.close(); } catch (SQLException ignored) { }
        }
    }

    private static void exec(Connection conn, String sql) throws SQLException {
        Statement st = conn.createStatement();
        try {
            boolean hasResult = st.execute(sql);
            while (hasResult || st.getUpdateCount() != -1) {
                hasResult = st.getMoreResults();
            }
        } finally {
            try { st.close(); } catch (SQLException ignored) { }
        }
    }

    private static int count(Connection conn, String sql) {
        Statement st = null;
        ResultSet rs = null;
        try {
            st = conn.createStatement();
            rs = st.executeQuery(sql);
            if (rs.next()) {
                return rs.getInt(1);
            }
            return 0;
        } catch (SQLException e) {
            return 0;
        } finally {
            if (rs != null) { try { rs.close(); } catch (SQLException ignored) { } }
            if (st != null) { try { st.close(); } catch (SQLException ignored) { } }
        }
    }

    private static String listDatabases(Connection conn) {
        StringBuilder sb = new StringBuilder();
        try (Statement st = conn.createStatement();
             ResultSet rs = st.executeQuery("SHOW DATABASES")) {
            while (rs.next()) {
                if (sb.length() > 0) { sb.append(", "); }
                sb.append(rs.getString(1));
            }
        } catch (SQLException e) {
            return "<error>";
        }
        return sb.toString();
    }

    private static String listUsers(Connection conn) {
        StringBuilder sb = new StringBuilder();
        try (Statement st = conn.createStatement();
             ResultSet rs = st.executeQuery("SELECT username FROM auth.user ORDER BY username")) {
            while (rs.next()) {
                if (sb.length() > 0) { sb.append(", "); }
                sb.append(rs.getString(1));
            }
        } catch (SQLException e) {
            return "<error>";
        }
        return sb.toString();
    }

    private static String arg(String[] args, int index, String def) {
        if (args.length > index && args[index] != null && args[index].length() > 0) {
            return args[index];
        }
        return def;
    }
}
