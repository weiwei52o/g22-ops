<%@ Page Language="C#" AutoEventWireup="true" CodeFile="MabinogiRank.aspx.cs" Inherits="Rank_ndrank" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>排行榜</title>
    <link href="css/style.css" rel="stylesheet" type="text/css">
</head>
<body>
	<form name="form1" method="post" action="MabinogiRank.aspx">
	<select name="select" size="1" onchange="form1.submit()">
	<option value="0">请选择</option>
	<option value="1">等级榜</option>
	</select>
	</form>
    <div class="ques-section-item">
    <div style="margin:left; width:610px;text-align:left; font-size:14px;color:gray">
        <span id="updatetime" runat="server"></span>
    </div>
	 <div class="ques-section-card">
	 <div class="ques-card-head ques-card-bul">
				<svg version="1.1" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" x="0px" y="0px" width="735px" height="30px" xml:space="preserve">
					<defs>
						<pattern id="water" width=".25" height="1.1" patternContentUnits="objectBoundingBox">
							<path fill="#fff" d="M0.25,1H0c0,0,0-0.659,0-0.916c0.083-0.303,0.158,0.334,0.25,0C0.25,0.327,0.25,1,0.25,1z"></path>
						</pattern>
						<g id="eff">
							<rect fill="url(#water)" x="-119.461" y="0" width="1200" height="120" opacity="0.3">
								<animate attributeType="xml" attributeName="x" from="-300" to="0" repeatCount="indefinite" dur="10s"></animate>
							</rect>
							<rect fill="url(#water)" y="5" width="1600" height="125" opacity="0.3" x="-399.447">
								<animate attributeType="xml" attributeName="x" from="-400" to="0" repeatCount="indefinite" dur="13s"></animate>
							</rect>
						</g>
					</defs>
					<use xlink:href="#eff" opacity="1" style="mix-blend-mode:normal;"></use>
				</svg>
	</div>
	 <div class="ques-card-title ques-card-title-top" id="leveltype" runat="server" >未选择排行榜类型</div>
	 <ul class="ques-card-list" id="rank" runat="server">
	 <li class="ques-card-list-noe">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg1" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name1" runat="server" ></div>
				<div class="ques-list-name-text" id="level1" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race1" runat="server"></div>
			<span class="ques-list-name-icon item-icon001" id="rank1" runat="server" ></span>
		</div>
	</li>
	 <li class="ques-card-list-two">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg2" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name2" runat="server" ></div>
				<div class="ques-list-name-text" id="level2" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race2" runat="server"></div>
			<span class="ques-list-name-icon item-icon002" id="rank2" runat="server" ></span>
		</div>
	</li>
	 <li class="ques-card-list-three">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg3" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name3" runat="server" ></div>
				<div class="ques-list-name-text" id="level3" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race3" runat="server"></div>
			<span class="ques-list-name-icon item-icon003" id="rank3" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg4" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name4" runat="server" ></div>
				<div class="ques-list-name-text" id="level4" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race4" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank4" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg5" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name5" runat="server" ></div>
				<div class="ques-list-name-text" id="level5" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race5" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank5" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg6" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name6" runat="server" ></div>
				<div class="ques-list-name-text" id="level6" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race6" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank6" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg7" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name7" runat="server" ></div>
				<div class="ques-list-name-text" id="level7" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race7" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank7" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg8" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name8" runat="server" ></div>
				<div class="ques-list-name-text" id="level8" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race8" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank8" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg9" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name9" runat="server" ></div>
				<div class="ques-list-name-text" id="level9" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race9" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank9" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg10" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name10" runat="server" ></div>
				<div class="ques-list-name-text" id="level10" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race10" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank10" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg11" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name11" runat="server" ></div>
				<div class="ques-list-name-text" id="level11" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race11" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank11" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg12" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name12" runat="server" ></div>
				<div class="ques-list-name-text" id="level12" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race12" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank12" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg13" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name13" runat="server" ></div>
				<div class="ques-list-name-text" id="level13" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race13" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank13" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg14" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name14" runat="server" ></div>
				<div class="ques-list-name-text" id="level14" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race14" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank14" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg15" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name15" runat="server" ></div>
				<div class="ques-list-name-text" id="level15" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race15" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank15" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg16" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name16" runat="server" ></div>
				<div class="ques-list-name-text" id="level16" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race16" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank16" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg17" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name17" runat="server" ></div>
				<div class="ques-list-name-text" id="level17" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race17" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank17" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg18" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name18" runat="server" ></div>
				<div class="ques-list-name-text" id="level18" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race18" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank18" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg19" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name19" runat="server" ></div>
				<div class="ques-list-name-text" id="level19" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race19" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank19" runat="server" ></span>
		</div>
	</li>
	<li class="">
		<div class="ques-list-box clearfix">
			<div class="ques-list-head">
				<div class="ques-list-image">
					<img src="#" id="userimg20" runat="server"/>
				</div>
			</div>
			<div class="ques-list-name">
				<div class="ques-list-name-head" id="name20" runat="server" ></div>
				<div class="ques-list-name-text" id="level20" runat="server" ></div>
			</div>
			<div class="ques-list-name-race" id="race20" runat="server"></div>
			<span class="ques-list-name-icon item-icon004" id="rank20" runat="server" ></span>
		</div>
	</li>

	 </ul>
	 </div>
    </div>
</body>
</html>
