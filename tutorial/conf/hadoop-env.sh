export JAVA_HOME=/opt/installs/jdk1.8
export HADOOP_HOME=/opt/installs/hadoop3.1.4
export HADOOP_CONF_DIR=/work/runtime
export HADOOP_COMMON_HOME=$HADOOP_HOME HADOOP_HDFS_HOME=$HADOOP_HOME
export HADOOP_MAPRED_HOME=$HADOOP_HOME HADOOP_YARN_HOME=$HADOOP_HOME
export ZOOKEEPER_HOME=/opt/installs/zookeeper3.4.6
export ZOO_LOG_DIR=/data/logs ZOOPIDFILE=/data/pid/zk.pid
export HADOOP_LOG_DIR=/data/logs HADOOP_PID_DIR=/data/pid
export HADOOP_HEAPSIZE_MAX=280
export JAVA_TOOL_OPTIONS="-XX:TieredStopAtLevel=1 -XX:ActiveProcessorCount=2 -XX:+UseSerialGC -Xss512k"
export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$ZOOKEEPER_HOME/bin:$PATH
