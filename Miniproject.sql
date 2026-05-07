CREATE DATABASE Social_Network_Ss12;

USE Social_Network_Ss12;

CREATE TABLE users(
	user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts(
	post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE comments(
	comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    user_id INT,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE friends(
	user_id INT,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    friend_id INT,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE,
    status VARCHAR(20) CHECK (status IN ('pending','accepted')),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id)
);

CREATE TABLE Likes(
	user_id INT,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    post_id INT,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, post_id)
);

INSERT INTO users(username,password, email) 
VALUES 
('Vu Anh Duc','123','vuanhduc@gmail.com'),
('Nguyen Hai Duong','123','haiduong@gmail.com'),
('Minh Hieu','123','minhhieu@gmail.com');

-- Posts
INSERT INTO posts(user_id, content) VALUES
(1, 'Hello world'),
(2, 'My first post'),
(3, 'Good morning');

-- Likes
INSERT INTO likes(user_id, post_id) VALUES
(2,1),
(3,1),
(1,2);

-- Comments
INSERT INTO comments(user_id, post_id, content) VALUES
(2,1,'Nice'),
(3,1,'Great'),
(1,2,'Cool');

-- Friends
INSERT INTO friends(user_id, friend_id, status) VALUES
(1,2,'accepted'),
(1,3,'accepted'),
(2,3,'pending');

-- REQ-06: Tối ưu hóa Newsfeed
CREATE INDEX idx_post_created_at ON Posts(created_at);

-- REQ-01: Hiển thị hồ sơ người dùng an toàn (không password)
CREATE VIEW vw_UserInfo 
AS
SELECT 	user_id, 
		username, 
        email, 
        created_at
FROM Users;

-- REQ-02: Báo cáo tương tác bài viết
CREATE VIEW vw_PostStatistics 
AS
SELECT 
    p.post_id, 
    p.content AS post_content, 
    u.username AS author_name,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM Posts p
JOIN Users u 
ON p.user_id = u.user_id
LEFT JOIN Likes l 
ON p.post_id = l.post_id
LEFT JOIN Comments c 
ON p.post_id = c.post_id
GROUP BY p.post_id;

-- REQ-03: Đăng ký người dùng mới
DELIMITER //
CREATE PROCEDURE sp_RegisterUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (
		SELECT 1 
        FROM Users 
        WHERE email = p_email
	) THEN
		SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO Users (username, password, email) 
        VALUES (p_username, p_password, p_email);
    END IF;
END //
DELIMITER ;

-- REQ-04: Đăng bài viết mới
DELIMITER //
CREATE PROCEDURE sp_CreatePost(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_post_id INT
)
BEGIN
    INSERT INTO Posts (user_id, content) 
    VALUES (p_user_id, p_content);
    
    SET p_post_id = LAST_INSERT_ID();
END //
DELIMITER ;

-- REQ-05: Lấy danh sách bạn bè phân trang
DELIMITER //
CREATE PROCEDURE sp_GetFriendsPaging(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    -- Lấy thông tin bạn bè (người dùng ở cả 2 đầu mối quan hệ nếu status = 'accepted')
    SELECT u.username, u.email
    FROM Users u
    WHERE u.user_id IN (
        SELECT friend_id 
        FROM Friends 
        WHERE user_id = p_user_id AND status = 'accepted'
        UNION
        SELECT user_id 
        FROM Friends 
        WHERE friend_id = p_user_id AND status = 'accepted'
    )
    LIMIT p_limit 
    OFFSET p_offset;
END //
DELIMITER ;