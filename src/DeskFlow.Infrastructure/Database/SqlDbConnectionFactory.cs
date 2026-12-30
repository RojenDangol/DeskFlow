using System.Data;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Database;

public sealed class SqlDbConnectionFactory(string connectionString) : IDbConnectionFactory
{
    public IDbConnection CreateConnection() => new SqlConnection(connectionString);
}
