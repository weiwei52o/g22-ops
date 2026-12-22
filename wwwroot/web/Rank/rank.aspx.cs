using System;
using System.Data;
using System.Data.SqlClient;
using System.Web.Configuration;
using System.Web.UI;

public partial class rank : Page
{
    // 页面加载事件
    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
        {
            LoadRankingData(); // 首次加载数据
        }
    }

    // 刷新按钮点击事件
    protected void btnRefresh_Click(object sender, EventArgs e)
    {
        LoadRankingData();
    }

    // 加载排行榜数据（修正：注释中文乱码）
    private void LoadRankingData()
    {
        try
        {
            lblStatus.Text = "正在加载数据...";
            
            string connStr = WebConfigurationManager.ConnectionStrings["MabinogiDB"].ConnectionString;
            string sql = "SELECT TOP 50 name, level, cumulatedlevel, rebirthday FROM Character ORDER BY cumulatedlevel DESC";
            
            using (SqlConnection conn = new SqlConnection(connStr))
            {
                SqlDataAdapter adapter = new SqlDataAdapter(sql, conn);
                DataSet ds = new DataSet();
                adapter.Fill(ds);
                
                gvRanking.DataSource = ds.Tables[0];
                gvRanking.DataBind();
                lblStatus.Text = String.Format("加载成功 ({0:HH:mm})", DateTime.Now);
            }
        }
        catch (Exception ex)
        {
            lblStatus.Text = String.Format("加载失败: {0}", ex.Message);
        }
    }
}
    