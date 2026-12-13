import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;

/**
 * 执行一个 .sql 文件（不需要 mysql 命令行客户端，只要有 JDBC 驱动即可）。
 *
 * usage:
 *   java -cp ".;C:\path\to\mysql-connector-java-5.1.46.jar" RunSql <file.sql> [host] [port] [user] [password] [database]
 *
 * 说明：
 *  - 文件中可以包含多条语句（依赖 allowMultiQueries）
 *  - SELECT 的结果会打印出来，方便校验
 */
public class RunSql {

    public static void main(String[] args) {
        if (args.length < 1) {
            System.out.println("usage: java RunSql <file.sql> [host] [port] [user] [password] [database]");
            return;
        }

        String file = args[0];
        String host = args.length > 1 ? args[1] : "127.0.0.1";
        String port = args.length > 2 ? args[2] : "3306";
        String user = args.length > 3 ? args[3] : "root";
        String pass = args.length > 4 ? args[4] : "123456";
        String database = args.length > 5 ? args[5] : "";

        Path path = Paths.get(file);
        if (!Files.exists(path)) {
            System.out.println("[FATAL] file not found: " + path.toAbsolutePath());
            return;
        }

        String opts = "?useUnicode=true&characterEncoding=utf-8"
                + "&useSSL=false&serverTimezone=UTC"
                + "&allowPublicKeyRetrieval=true"
                + "&allowMultiQueries=true"
                + "&connectTimeout=5000";

        String url = "jdbc:mysql://" + host + ":" + port + "/" + database + opts;

        try {
            Class.forName("com.mysql.jdbc.Driver");
        } catch (Throwable t) {
            System.out.println("[FATAL] MySQL JDBC driver not found on classpath.");
            return;
        }

        String sql;
        try {
            sql = new String(Files.readAllBytes(path), StandardCharsets.UTF_8);
        } catch (Exception e) {
            System.out.println("[FATAL] cannot read file: " + e.getMessage());
            return;
        }
        if (sql.length() > 0 && sql.charAt(0) == '\uFEFF') {
            sql = sql.substring(1);
        }

        System.out.println("file    : " + path.toAbsolutePath());
        System.out.println("target  : " + host + ":" + port + (database.isEmpty() ? "" : "/" + database));

        try (Connection conn = DriverManager.getConnection(url, user, pass)) {
            System.out.println("connected: " + conn.getMetaData().getDatabaseProductVersion());
            conn.setAutoCommit(true);

            try (Statement st = conn.createStatement()) {
                boolean hasResultSet = st.execute(sql);
                int index = 0;
                while (true) {
                    if (hasResultSet) {
                        index++;
                        printResultSet(st.getResultSet(), index);
                    } else {
                        int updated = st.getUpdateCount();
                        if (updated == -1) {
                            break;
                        }
                        if (updated >= 0) {
                            System.out.println("updated " + updated + " row(s)");
                        }
                    }
                    hasResultSet = st.getMoreResults();
                }
            }

            System.out.println("DONE");
        } catch (SQLException e) {
            System.out.println("[FATAL] sql error: code=" + e.getErrorCode() + " state=" + e.getSQLState());
            System.out.println(e.getMessage());
        }
    }

    private static void printResultSet(ResultSet rs, int index) throws SQLException {
        if (rs == null) {
            return;
        }
        try (ResultSet r = rs) {
            ResultSetMetaData md = r.getMetaData();
            int columns = md.getColumnCount();

            StringBuilder head = new StringBuilder();
            for (int i = 1; i <= columns; i++) {
                if (i > 1) {
                    head.append(" | ");
                }
                head.append(md.getColumnLabel(i));
            }
            System.out.println("--- result " + index + " ---");
            System.out.println(head);

            int rows = 0;
            while (r.next()) {
                StringBuilder line = new StringBuilder();
                for (int i = 1; i <= columns; i++) {
                    if (i > 1) {
                        line.append(" | ");
                    }
                    line.append(r.getString(i));
                }
                System.out.println(line);
                rows++;
            }
            System.out.println("(" + rows + " row(s))");
        }
    }
}
