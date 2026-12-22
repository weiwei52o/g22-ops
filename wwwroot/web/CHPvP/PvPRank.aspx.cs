using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Web;
using System.Web.Configuration;
using System.Web.UI;
using System.Web.UI.WebControls;
using System.Linq;

// PVP角色数据模型：保留CharacterId（查询需要），但前端不显示
public class PvPRoleInfo
{
    public int Rank { get; set; }             // 排名序号
    public long CharacterId { get; set; }    // 角色ID（后端查询用，前端隐藏）
    public string CharacterName { get; set; } // 角色名
    public long WinCount { get; set; }       // 胜利次数
    public long LoseCount { get; set; }      // 负场次数
    public decimal WinRate { get; set; }     // 胜率
}

public partial class PvPRank_PvPRank : System.Web.UI.Page
{
    // 配置常量：服务器名仅用于查询，前端不显示
	private readonly List<string> _blockedRoles = new List<string> { "npc001", "npc002", "npc003", "npchouse" };
    private const string DEFAULT_SERVER_NAME = "Shenqi"; // 需按实际数据库修改
    private const int DEFAULT_PAGE_SIZE = 10;
    private const int DEFAULT_SORT_TYPE = 1;

    private readonly string _connStr = WebConfigurationManager.ConnectionStrings["mabinogi"].ConnectionString;

    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
        {
            LoadUrlParams();
            LoadPvPRankData(DEFAULT_SERVER_NAME); // 服务器名仅用于查询，不显示到前端
        }
    }

    protected void BtnSort_Click(object sender, EventArgs e)
    {
        Button btn = (Button)sender;
        int newSortType = Convert.ToInt32(btn.CommandArgument);
        hfCurrentSortType.Value = newSortType.ToString();
        hfCurrentPage.Value = "1";
        UpdateSortButtonStyle(newSortType);
        LoadPvPRankData(DEFAULT_SERVER_NAME);
    }

    private void LoadUrlParams()
    {
        // 排序类型
        if (!string.IsNullOrEmpty(Request.QueryString["SortType"]) && (Request.QueryString["SortType"] == "1" || Request.QueryString["SortType"] == "2"))
        {
            hfCurrentSortType.Value = Request.QueryString["SortType"];
            UpdateSortButtonStyle(Convert.ToInt32(hfCurrentSortType.Value));
        }
        else
        {
            hfCurrentSortType.Value = DEFAULT_SORT_TYPE.ToString();
            UpdateSortButtonStyle(DEFAULT_SORT_TYPE);
        }

        // 页码（C# 5兼容）
        int page = 0;
        if (!string.IsNullOrEmpty(Request.QueryString["Page"]) && int.TryParse(Request.QueryString["Page"], out page) && page > 0)
        {
            hfCurrentPage.Value = page.ToString();
        }
        else
        {
            hfCurrentPage.Value = "1";
        }
    }

    /// <summary>
    /// 核心：加载PVP数据，已移除服务器名称显示
	
    /// </summary>
private void LoadPvPRankData(string serverName)
{
    int sortType = Convert.ToInt32(hfCurrentSortType.Value);
    int page = Convert.ToInt32(hfCurrentPage.Value);
    int pageSize = DEFAULT_PAGE_SIZE;
    string sortDesc = sortType == 1 ? "胜利次数" : "胜率";

    try
    {
        if (string.IsNullOrEmpty(_connStr))
            throw new Exception("数据库连接未配置，请检查web.config");

        byte hasNextPage = 0;
        List<PvPRoleInfo> rankList = QueryPvPRoleData(serverName, page, pageSize, sortType, out hasNextPage);

        // 核心修改：同时过滤屏蔽角色和胜率为0的角色
        if (rankList != null)
        {
            rankList = rankList
                .Where(r => 
                    !_blockedRoles.Contains(r.CharacterName)  // 排除屏蔽角色
                    && r.WinRate > 0                          // 排除胜率为0的角色
                )
                .ToList();

            // 过滤后重新计算排名（确保连续）
            for (int i = 0; i < rankList.Count; i++)
            {
                rankList[i].Rank = i + 1;
            }
        }

        // 后续数据绑定逻辑不变...
        if (rankList != null && rankList.Count > 0)
        {
            gvPvPRank.DataSource = rankList;
            gvPvPRank.DataBind();
            litTips.Text = string.Format("<div class='tips tips-success'>已加载PVP排名（按{1}降序，第{2}页，共{3}条）</div>",
                serverName, sortDesc, page, rankList.Count);
        }
        else
        {
            gvPvPRank.DataSource = null;
            gvPvPRank.DataBind();
            litTips.Text = string.Format("<div class='tips tips-success'>暂无符合条件的PVP数据（按{1}降序，第{2}页）</div>",
                serverName, sortDesc, page);
        }

        GeneratePageInfo(sortType, page, pageSize, hasNextPage);
    }
    catch (Exception ex)
    {
        litTips.Text = string.Format("<div class='tips tips-error'>数据加载失败：{0}</div>", ex.Message);
        litPageInfo.Text = "";
    }
}

    private void UpdateSortButtonStyle(int sortType)
    {
        btnSortWinCount.CssClass = "sort-btn";
        btnSortWinRate.CssClass = "sort-btn";
        if (sortType == 1) btnSortWinCount.CssClass = "sort-btn active";
        else btnSortWinRate.CssClass = "sort-btn active";
    }

    /// <summary>
    /// 数据库查询：仍需服务器名筛选数据，但前端不显示
    /// </summary>
    private List<PvPRoleInfo> QueryPvPRoleData(string serverName, int page, int pageSize, int sortType, out byte hasNextPage)
    {
        var rankList = new List<PvPRoleInfo>();
        hasNextPage = 0;
        int totalCount = 0;
        int startRow = (page - 1) * pageSize + 1;
        int endRow = page * pageSize;

        string sortSql = sortType == 2
            ? "CASE WHEN (p.winCnt + p.loseCnt) = 0 THEN 0.00 ELSE CONVERT(DECIMAL(5,2), p.winCnt)/(p.winCnt+p.loseCnt)*100 END DESC"
            : "p.winCnt DESC";

        string sql = string.Format(@"
WITH PvPRoleCTE AS (
    SELECT 
        p.id AS CharId, c.name AS CharName, p.winCnt AS WinCnt, p.loseCnt AS LoseCnt,
        CASE WHEN (p.winCnt + p.loseCnt) = 0 THEN 0.00 ELSE CONVERT(DECIMAL(5,2), p.winCnt)/(p.winCnt+p.loseCnt)*100 END AS WinRate,
        COUNT(*) OVER () AS TotalRows, ROW_NUMBER() OVER (ORDER BY {0}) AS RowNum
    FROM dbo.character_pvp p
    INNER JOIN dbo.Character c ON p.id = c.id
    INNER JOIN dbo.account_character_ref acr ON p.id = acr.characterid
    WHERE c.delete_time IS NULL AND UPPER(acr.server) = UPPER(@ServerName)
)
SELECT CharId, CharName, WinCnt, LoseCnt, WinRate, TotalRows FROM PvPRoleCTE WHERE RowNum BETWEEN @StartRow AND @EndRow;", sortSql);

        SqlConnection conn = null;
        SqlDataReader reader = null;

        try
        {
            conn = new SqlConnection(_connStr);
            conn.Open();
            var cmd = new SqlCommand(sql, conn) { CommandType = CommandType.Text };
            cmd.Parameters.Add("@ServerName", SqlDbType.NVarChar, 128).Value = serverName;
            cmd.Parameters.Add("@StartRow", SqlDbType.Int).Value = startRow;
            cmd.Parameters.Add("@EndRow", SqlDbType.Int).Value = endRow;

            reader = cmd.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    if (totalCount == 0)
                    {
                        totalCount = reader.GetInt32(reader.GetOrdinal("TotalRows"));
                        hasNextPage = endRow < totalCount ? (byte)1 : (byte)0;
                    }
                    int rank = startRow + rankList.Count;
                    rankList.Add(new PvPRoleInfo
                    {
                        Rank = rank,
                        CharacterId = reader.GetInt64(reader.GetOrdinal("CharId")),
                        CharacterName = reader.IsDBNull(reader.GetOrdinal("CharName")) ? "" : reader.GetString(reader.GetOrdinal("CharName")),
                        WinCount = reader.GetInt64(reader.GetOrdinal("WinCnt")),
                        LoseCount = reader.GetInt64(reader.GetOrdinal("LoseCnt")),
                        WinRate = reader.GetDecimal(reader.GetOrdinal("WinRate"))
                    });
                }
            }
            return rankList;
        }
        finally
        {
            if (reader != null && !reader.IsClosed) reader.Close();
            if (conn != null && conn.State == ConnectionState.Open) conn.Close();
        }
    }

    private void GeneratePageInfo(int sortType, int currentPage, int pageSize, byte hasNextPage)
    {
        if (hasNextPage == 1)
        {
            int nextPage = currentPage + 1;
            string nextPageUrl = string.Format("?SortType={0}&Page={1}", sortType, nextPage);
            litPageInfo.Text = string.Format("当前页：{0} | 每页条数：{1} | <a href='{2}'>下一页（{3}）</a>",
                currentPage, pageSize, nextPageUrl, nextPage);
        }
        else
        {
            litPageInfo.Text = string.Format("当前页：{0} | 每页条数：{1} | 已到最后一页",
                currentPage, pageSize);
        }
    }

    protected void GvPvPRank_RowDataBound(object sender, GridViewRowEventArgs e)
    {
        if (e.Row.RowType == DataControlRowType.DataRow)
        {
            int rank = Convert.ToInt32(DataBinder.Eval(e.Row.DataItem, "Rank"));
            if (rank <= 3) e.Row.Cells[0].CssClass = "rank-top3";
        }
    }
}